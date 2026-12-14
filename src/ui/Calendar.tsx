// Lịch: Ngày, 3 ngày, Tuần, Tháng; thời khoá biểu tuần mẫu; nhập file .ics.
import { ArrowLeft, ArrowRight, Bell, CalendarOff, Pencil, Plus, Trash2, Upload } from 'lucide-react';
import { useEffect, useRef, useState } from 'react';
import { addDays, hhmm, keyOf, minOf, monday, shortDate, toMin, wd, weekdayLong, weekdayShort } from '../data/day';
import { type CalEvent, makeEvent } from '../data/models';
import { kinds, labelOf } from '../data/options';
import { app, useApp } from '../data/store';
import { focus } from '../logic/focus';
import { parseIcs } from '../logic/ics';
import { planDay } from '../logic/reminders';
import { Chip, Chips, Info, Modal, toast, Toggle, useNow } from './common';

/** [màu viền, màu nền] theo loại lịch. */
export const evColor = (kind: string): [string, string] =>
  kind === 'teach' ? ['var(--amber)', 'var(--amberT)'] : kind === 'sport' ? ['var(--green)', 'var(--greenT)'] : kind === 'task' ? ['var(--ink2)', 'var(--cell)'] : ['#4C86C6', 'rgba(76,134,198,.18)'];

/** Chọn file .ics rồi thêm các buổi; bỏ qua buổi đã có để nhập lại không bị trùng. */
export function importIcs() {
  const inp = document.createElement('input');
  inp.type = 'file';
  inp.accept = '.ics,text/calendar';
  inp.onchange = async () => {
    const file = inp.files?.[0];
    if (!file) return;
    try {
      const found = parseIcs(await file.text());
      const id = (e: CalEvent) => [e.title, e.start, e.end, e.days.join(), e.dateKey].join('|');
      const have = new Set(app.events.map(id));
      const fresh = found.filter((e) => !have.has(id(e)));
      app.events.push(...fresh);
      app.changed();
      toast(!found.length ? 'Không đọc được buổi nào trong file này.' : !fresh.length ? 'Các buổi trong file này đã có sẵn.' : `Đã nhập ${fresh.length} buổi.`);
    } catch {
      toast('Không mở được file. Thử xuất lại file .ics nhé.');
    }
  };
  inp.click();
}

const H = 50; // điểm ảnh mỗi giờ
const FROM = 7 * 60;
const TO = 22 * 60;

/** Xếp các buổi trùng giờ vào các làn cạnh nhau. */
function lanes(evs: CalEvent[]) {
  const out: { e: CalEvent; lane: number; n: number }[] = [];
  let group: typeof out = [];
  let end = -1;
  for (const e of evs) {
    if (e.start >= end) group = [];
    const used = new Set(group.filter((x) => x.e.end > e.start).map((x) => x.lane));
    let lane = 0;
    while (used.has(lane)) lane++;
    const it = { e, lane, n: 1 };
    group.push(it);
    out.push(it);
    const n = Math.max(...group.map((x) => x.lane)) + 1;
    group.forEach((x) => (x.n = n));
    end = Math.max(end, e.end);
  }
  return out;
}

export function Calendar() {
  useApp();
  const now = useNow();
  const [view, setView] = useState(() => (innerWidth < 700 ? 1 : 2)); // Ngày, 3 ngày, Tuần, Tháng
  const [anchor, setAnchor] = useState(app.today);
  const [form, setForm] = useState<{ edit?: CalEvent; day?: Date } | null>(null);
  const [open, setOpen] = useState<{ e: CalEvent; d: Date } | null>(null);
  const [template, setTemplate] = useState(false);
  const n = [1, 3, 7][view] ?? 0;
  const start = view === 2 ? monday(anchor) : anchor;
  const days = Array.from({ length: n }, (_, i) => addDays(start, i));
  const plans = planDay(app, { inFocus: focus.active && app.profile.focusDnd });
  const weekly = app.events.filter((e) => e.days.length).reduce((a, e) => a + e.days.length, 0);
  const move = (dir: number) => setAnchor(view === 3 ? new Date(anchor.getFullYear(), anchor.getMonth() + dir, 1) : addDays(anchor, dir * n));
  const end = days[days.length - 1];

  return (
    <div className="page" style={{ maxWidth: 1340 }}>
      <div className="head">
        <div>
          <p className="lbl">Lịch và thời khoá biểu</p>
          <h1 className="ttl">
            Tháng {start.getMonth() + 1}
            {view === 3 ? `, ${start.getFullYear()}` : view === 0 ? ` · ${shortDate(start)}` : ` · ${start.getDate()}${start.getMonth() === end.getMonth() ? '' : `/${start.getMonth() + 1}`} – ${end.getDate()}/${end.getMonth() + 1}`}
          </h1>
        </div>
        <div className="flex wrap g10">
          <div className="tabs">
            {['Ngày', '3 ngày', 'Tuần', 'Tháng'].map((l, i) => (
              <Chip key={l} on={view === i} onClick={() => setView(i)}>
                {l}
              </Chip>
            ))}
          </div>
          <div className="flex g4">
            <button className="ib c" aria-label="Trước" onClick={() => move(-1)}>
              <ArrowLeft size={18} />
            </button>
            <button className="btn b2" onClick={() => setAnchor(app.today)}>
              Hôm nay
            </button>
            <button className="ib c" aria-label="Sau" onClick={() => move(1)}>
              <ArrowRight size={18} />
            </button>
          </div>
          <button className="btn b1" onClick={() => setForm({})}>
            <Plus size={17} /> Thêm lịch
          </button>
        </div>
      </div>
      <div className="two">
        <div>
          {view === 3 ? (
            <Month
              first={start}
              onPick={(d) => {
                setAnchor(d);
                setView(0);
              }}
            />
          ) : (
            <Grid days={days} now={now} plans={plans} onOpen={(e, d) => setOpen({ e, d })} />
          )}
        </div>
        <div>
          <section className="card pad g10">
            <p className="lbl">Hôm nay Dizzy sẽ nhắc</p>
            {!plans.length && <p className="mut">Không còn lời nhắc nào hôm nay.</p>}
            {plans.map((p, i) => (
              <div key={i} className="flex g10" style={{ alignItems: 'flex-start' }}>
                <b className="num sm" style={{ width: 40, paddingTop: 1 }}>
                  {hhmm(p.at)}
                </b>
                <span className="sm grow">{p.body}</span>
              </div>
            ))}
            <Info icon={Bell}>
              {app.profile.notifAllowed ? (
                'Không nhắc trong giờ bận, lúc Focus và từ 22:00 đến 07:00. Cần mở DisGret ở một tab, tab nền cũng được.'
              ) : (
                <>
                  Thông báo đang tắt, Dizzy chỉ nhắc ngay trong trang. <a href="#/cai-dat/nhac-nho">Bật trong Cài đặt</a>
                </>
              )}
            </Info>
          </section>
          <section className="card pad g8">
            <p className="lbl">Chú thích</p>
            {kinds.slice(0, 3).map((k) => (
              <span key={k.id} className="flex g8 sm">
                <span style={{ width: 16, height: 16, borderRadius: 5, background: evColor(k.id)[1], borderLeft: `3px solid ${evColor(k.id)[0]}` }} /> {k.label}
              </span>
            ))}
            <span className="flex g8 sm">
              <span style={{ width: 16, height: 16, borderRadius: 5, border: '1.5px dashed var(--green)' }} /> Dizzy nhắc
            </span>
            <span className="flex g8 sm">
              <span style={{ width: 16, height: 2, background: 'var(--red)' }} /> Bây giờ
            </span>
          </section>
          <section className="card pad g10">
            <p className="lbl">Thời khoá biểu</p>
            <p>{weekly ? `Tuần mẫu · ${weekly} buổi` : 'Chưa có. Thêm vào để Dizzy biết lúc nào bạn bận.'}</p>
            <div className="flex wrap g8">
              <button className="btn b2 sml" onClick={() => setTemplate(true)}>
                <Pencil size={15} /> Sửa tuần mẫu
              </button>
              <button className="btn b2 sml" onClick={importIcs}>
                <Upload size={15} /> Nhập .ics
              </button>
            </div>
          </section>
        </div>
      </div>
      {form && <EventModal {...form} onClose={() => setForm(null)} />}
      {template && <WeekTemplate onClose={() => setTemplate(false)} />}
      {open && (
        <Modal title={open.e.title} onClose={() => setOpen(null)} width={440}>
          <p className="mut">
            {labelOf(kinds, open.e.kind)} · {shortDate(open.d)} · {hhmm(open.e.start)}–{hhmm(open.e.end)}
            {open.e.place && ` · ${open.e.place}`}
          </p>
          <div className="col g8">
            {open.e.days.length > 0 && (
              <button
                className="btn b2 wide"
                onClick={() => {
                  const { e, d } = open;
                  e.skip.push(keyOf(d));
                  app.changed();
                  setOpen(null);
                  toast(`Đã bỏ buổi ${shortDate(d)}.`, () => {
                    e.skip = e.skip.filter((k) => k !== keyOf(d));
                    app.changed();
                  });
                }}
              >
                <CalendarOff size={17} /> Bỏ buổi này ({shortDate(open.d)})
              </button>
            )}
            <button
              className="btn b2 wide"
              onClick={() => {
                setForm({ edit: open.e });
                setOpen(null);
              }}
            >
              <Pencil size={17} /> Sửa
            </button>
            <button
              className="btn b2 wide red"
              onClick={() => {
                removeEvent(open.e);
                setOpen(null);
              }}
            >
              <Trash2 size={17} /> Xoá lịch này
            </button>
          </div>
        </Modal>
      )}
    </div>
  );
}

function removeEvent(e: CalEvent) {
  app.events = app.events.filter((x) => x.id !== e.id);
  app.changed();
  toast(`Đã xoá “${e.title}”.`, () => {
    app.events.push(e);
    app.changed();
  });
}

function Grid({ days, now, plans, onOpen }: { days: Date[]; now: Date; plans: ReturnType<typeof planDay>; onOpen: (e: CalEvent, d: Date) => void }) {
  // Có buổi trước 7:00 hoặc sau 22:00 thì nới khung giờ cho vừa.
  const all = days.flatMap((d) => app.eventsOn(d));
  const from = Math.floor(Math.min(FROM, ...all.map((e) => e.start)) / 60) * 60;
  const to = Math.ceil(Math.max(TO, ...all.map((e) => e.end)) / 60) * 60;
  const y = (m: number) => ((m - from) / 60) * H;
  const nowM = minOf(now);
  const nowK = keyOf(now);
  const cols = `46px repeat(${days.length},minmax(${days.length === 7 ? 84 : 0}px,1fr))`;
  const remind = plans.find((p) => p.id === 'task' || p.id === 'later');
  const tasksOn = (d: Date) => app.tasks.filter((t) => !t.doneAt && ((t.dueKey === keyOf(d) && t.dueKey >= app.todayK) || (keyOf(d) === app.todayK && t.dueKey < app.todayK)));
  const line = '1px solid var(--line)';
  return (
    <section className="card" style={{ overflowX: 'auto' }}>
      <div className="cal" style={{ gridTemplateColumns: cols, minWidth: days.length === 7 ? 660 : 0, overflow: 'visible' }}>
        <div />
        {days.map((d) => {
          const today = keyOf(d) === app.todayK;
          return (
            <div key={keyOf(d)} style={{ textAlign: 'center', padding: '12px 4px 8px', borderLeft: line }}>
              <div className="sm mut">{weekdayShort[wd(d) - 1]}</div>
              <b className="num" style={{ display: 'inline-grid', placeItems: 'center', width: 32, height: 32, borderRadius: 99, fontSize: 16, ...(today && { background: 'var(--pri)', color: 'var(--onpri)' }) }}>
                {d.getDate()}
              </b>
            </div>
          );
        })}
        <div className="sm mut" style={{ fontSize: 10.5, padding: '5px 2px', textAlign: 'center', borderBottom: line }}>
          Việc lẻ
        </div>
        {days.map((d) => (
          <div key={keyOf(d)} style={{ borderLeft: line, borderBottom: line, padding: '3px 3px 1px', minHeight: 26, minWidth: 0 }}>
            {tasksOn(d).map((t) => {
              const late = t.dueKey < app.todayK;
              return (
                <span key={t.id} className="pill" title={t.title} style={{ whiteSpace: 'nowrap', ...(late && { background: 'var(--redT)', color: 'var(--red)' }) }}>
                  {late ? `${t.title} · quá hạn` : `Hạn: ${t.title}`}
                </span>
              );
            })}
          </div>
        ))}
        <div style={{ position: 'relative', height: y(to) + 12 }}>
          {Array.from({ length: (to - from) / 60 + 1 }, (_, i) => (
            <span key={i} className="num mut" style={{ position: 'absolute', right: 6, top: i * H - (i ? 7 : 0), fontSize: 11 }}>
              {hhmm(from + i * 60)}
            </span>
          ))}
        </div>
        {days.map((d) => {
          const today = keyOf(d) === app.todayK;
          return (
            <div key={keyOf(d)} style={{ position: 'relative', borderLeft: line, height: y(to) + 12, backgroundImage: 'linear-gradient(var(--line) 1px,transparent 1px)', backgroundSize: `100% ${H}px`, ...(today && { backgroundColor: 'var(--greenT)' }) }}>
              {lanes(app.eventsOn(d)).map(({ e, lane, n }) => {
                const [c, bg] = evColor(e.kind);
                return (
                  <button
                    key={e.id}
                    className="ev"
                    title={`${e.title} ${hhmm(e.start)}–${hhmm(e.end)}`}
                    style={{ top: y(e.start) + 1, height: Math.max(20, y(e.end) - y(e.start) - 2), left: `calc(${(lane / n) * 100}% + 2px)`, width: `calc(${100 / n}% - 4px)`, borderColor: c, background: `linear-gradient(${bg},${bg}),var(--card)`, color: 'var(--ink)' }}
                    onClick={() => onOpen(e, d)}
                  >
                    <b>{e.title}</b>
                    <span className="num">
                      {hhmm(e.start)}–{hhmm(e.end)}
                    </span>
                    {e.place && <div className="mut">{e.place}</div>}
                  </button>
                );
              })}
              {today && remind && remind.at >= from && remind.at <= to && (
                <div className="ev" title={remind.body} style={{ top: y(remind.at), height: 24, left: 2, right: 2, border: '1.5px dashed var(--green)', color: 'var(--green)', background: 'var(--card)', fontWeight: 700, whiteSpace: 'nowrap', cursor: 'default', padding: '2px 6px' }}>
                  {hhmm(remind.at)} Nhắc
                </div>
              )}
              {keyOf(d) === nowK && nowM >= from && nowM <= to && (
                <div style={{ position: 'absolute', left: 0, right: 0, top: y(nowM), height: 2, background: 'var(--red)', pointerEvents: 'none' }}>
                  <span style={{ position: 'absolute', left: -4, top: -3, width: 8, height: 8, borderRadius: 9, background: 'var(--red)' }} />
                </div>
              )}
            </div>
          );
        })}
      </div>
    </section>
  );
}

function Month({ first, onPick }: { first: Date; onPick: (d: Date) => void }) {
  const m0 = new Date(first.getFullYear(), first.getMonth(), 1);
  const start = monday(m0);
  return (
    <section className="card" style={{ padding: 14 }}>
      <div style={{ display: 'grid', gridTemplateColumns: 'repeat(7,minmax(0,1fr))', gap: 6 }}>
        {weekdayShort.map((w) => (
          <div key={w} className="sm mut" style={{ textAlign: 'center', fontWeight: 700 }}>
            {w}
          </div>
        ))}
        {Array.from({ length: 42 }, (_, i) => {
          const d = addDays(start, i);
          const evs = app.eventsOn(d);
          const today = keyOf(d) === app.todayK;
          const inM = d.getMonth() === m0.getMonth();
          return (
            <button key={i} aria-label={`${shortDate(d)}, ${evs.length} lịch`} onClick={() => onPick(d)} style={{ minHeight: 84, borderRadius: 12, border: '1px solid var(--line)', background: 'none', textAlign: 'left', padding: 6, cursor: 'pointer', opacity: inM ? 1 : 0.4, overflow: 'hidden', display: 'flex', flexDirection: 'column', alignItems: 'stretch', justifyContent: 'flex-start' }}>
              <b className="num" style={{ display: 'inline-grid', placeItems: 'center', width: 26, height: 26, borderRadius: 99, ...(today && { background: 'var(--pri)', color: 'var(--onpri)' }) }}>
                {d.getDate()}
              </b>
              {evs.slice(0, 2).map((e) => (
                <span key={e.id} className="pill" style={{ background: evColor(e.kind)[1], whiteSpace: 'nowrap', fontWeight: 600 }}>
                  {e.title}
                </span>
              ))}
              {evs.length > 2 && <span className="sm mut">+{evs.length - 2}</span>}
            </button>
          );
        })}
      </div>
    </section>
  );
}

function EventModal({ edit, day, onClose }: { edit?: CalEvent; day?: Date; onClose: () => void }) {
  const [e, set] = useState<CalEvent>(() => structuredClone(edit ?? makeEvent({ title: '', start: 450, end: 570, days: day ? [wd(day)] : [], dateKey: app.todayK })));
  const up = (o: Partial<CalEvent>) => set({ ...e, ...o });
  const weekly = e.days.length > 0;
  const bad = e.end <= e.start;
  const time = (label: string, v: number, on: (m: number) => void) => (
    <label className="f grow">
      {label}
      <input type="time" className="inp" required value={`${hhmm(v)}`.padStart(5, '0')} onChange={(x) => x.target.value && on(toMin(x.target.value))} />
    </label>
  );
  const save = (x: React.FormEvent) => {
    x.preventDefault();
    const title = e.title.trim();
    if (!title) return toast('Đặt tên cho lịch trước nhé.');
    if (bad) return;
    const out = { ...e, title, place: e.place.trim(), dateKey: weekly ? null : (e.dateKey ?? app.todayK), fromKey: weekly ? (e.fromKey ?? app.todayK) : null, untilKey: weekly ? e.untilKey : null };
    app.events = edit ? app.events.map((y) => (y.id === e.id ? out : y)) : [...app.events, out];
    app.changed();
    toast(edit ? 'Đã lưu lịch.' : `Đã thêm “${title}”.`);
    onClose();
  };
  return (
    <Modal title={edit ? 'Sửa lịch' : 'Lịch mới'} onClose={onClose}>
      <form className="col g14" onSubmit={save}>
        <label className="f">
          Tên lịch
          <input className="inp" autoFocus maxLength={40} value={e.title} placeholder="Ví dụ: Toán rời rạc" onChange={(x) => up({ title: x.target.value })} />
        </label>
        <div className="col g8">
          <b style={{ fontSize: 13 }}>Loại lịch</b>
          <Chips opts={kinds} value={e.kind} onPick={(kind) => up({ kind })} />
        </div>
        <div className="col g8">
          <b style={{ fontSize: 13 }}>Lặp lại hằng tuần</b>
          <div className="flex wrap g6">
            {weekdayShort.map((l, i) => (
              <Chip key={l} on={e.days.includes(i + 1)} onClick={() => up({ days: e.days.includes(i + 1) ? e.days.filter((d) => d !== i + 1) : [...e.days, i + 1].sort() })}>
                {l}
              </Chip>
            ))}
          </div>
          {!weekly && (
            <label className="f">
              Hoặc một lần vào ngày
              <input type="date" className="inp" required value={e.dateKey ?? app.todayK} onChange={(x) => x.target.value && up({ dateKey: x.target.value })} />
            </label>
          )}
        </div>
        <div className="flex g10">
          {time('Từ', e.start, (start) => up({ start, end: e.end <= start ? Math.min(start + 45, 1439) : e.end }))}
          {time('Đến', e.end, (end) => up({ end }))}
        </div>
        {bad && <p className="sm red">Giờ kết thúc phải sau giờ bắt đầu.</p>}
        <label className="f">
          Địa điểm (không bắt buộc)
          <input className="inp" maxLength={40} value={e.place} onChange={(x) => up({ place: x.target.value })} />
        </label>
        <div className="lines">
          <Toggle on={e.quiet} onChange={(quiet) => up({ quiet })} title="Đang bận, Dizzy im lặng" sub="Không nhắc việc khác trong giờ này" />
          <Toggle on={e.prep} onChange={(prep) => up({ prep })} title="Nhắc chuẩn bị trước 15 phút" sub="Một thông báo trước khi bắt đầu" />
        </div>
        <div className="flex wrap g10">
          <button className="btn b1" disabled={!e.title.trim() || bad}>
            Lưu
          </button>
          <button type="button" className="btn b2" onClick={onClose}>
            Huỷ
          </button>
          {edit && (
            <button
              type="button"
              className="btn red"
              style={{ background: 'none', marginLeft: 'auto' }}
              onClick={() => {
                removeEvent(edit);
                onClose();
              }}
            >
              <Trash2 size={16} /> Xoá
            </button>
          )}
        </div>
      </form>
    </Modal>
  );
}

/** Tự nhập tuần mẫu: lặp lại mỗi tuần. */
export function WeekTemplate({ onClose }: { onClose: () => void }) {
  useApp();
  const [form, setForm] = useState<{ edit?: CalEvent; day?: Date } | null>(null);
  const list = useRef<HTMLDivElement>(null);
  useEffect(() => list.current?.focus(), []);
  const mon = monday(app.today);
  const weekly = app.events.filter((e) => e.days.length).sort((a, b) => a.start - b.start);
  return (
    <>
      <Modal title="Thời khoá biểu tuần mẫu" onClose={onClose}>
        <button className="btn b2" onClick={importIcs}>
          <Upload size={16} /> Nhập file lịch (.ics)
        </button>
        <p className="sm mut">Xuất từ Google Calendar hoặc cổng thông tin trường. Hoặc tự nhập từng buổi bên dưới.</p>
        <div className="lines" ref={list} tabIndex={-1} style={{ outline: 'none' }}>
          {weekdayLong.map((l, i) => (
            <div key={l} className="flex g10" style={{ padding: '8px 0', alignItems: 'flex-start' }}>
              <b style={{ width: 84, paddingTop: 9 }}>{l}</b>
              <div className="grow col g4" style={{ paddingTop: 4 }}>
                {weekly
                  .filter((e) => e.days.includes(i + 1))
                  .map((e) => (
                    <button key={e.id} className="pill" style={{ background: evColor(e.kind)[1], cursor: 'pointer', padding: '7px 10px', fontSize: 13 }} onClick={() => setForm({ edit: e })}>
                      <span className="num">
                        {hhmm(e.start)}–{hhmm(e.end)}
                      </span>{' '}
                      {e.title}
                    </button>
                  ))}
                {!weekly.some((e) => e.days.includes(i + 1)) && (
                  <span className="mut sm" style={{ paddingTop: 6 }}>
                    Chưa có buổi nào
                  </span>
                )}
              </div>
              <button className="ib" aria-label={`Thêm buổi ${l}`} onClick={() => setForm({ day: addDays(mon, i) })}>
                <Plus size={18} />
              </button>
            </div>
          ))}
        </div>
        <p className="sm mut">Tuần mẫu lặp lại mỗi tuần. Nghỉ một buổi: bấm buổi đó trên lịch, chọn “Bỏ buổi này”.</p>
        <button className="btn b1" onClick={onClose}>
          Xong
        </button>
      </Modal>
      {form && <EventModal {...form} onClose={() => setForm(null)} />}
    </>
  );
}
