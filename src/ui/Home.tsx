// Trang chủ: hôm nay còn gì, khi nào Dizzy nhắc, lịch và tuần này.
import { Bell, CalendarClock, List, Minus, Plus, Settings as Cog, Timer, Trash2 } from 'lucide-react';
import { useState } from 'react';
import { addDays, clock, dayOf, greeting, hhmm, keyOf, longDate, minOf, monday, parseKey, shortDate } from '../data/day';
import { newId, type Task } from '../data/models';
import { pearlRule, pearlText } from '../data/options';
import { app, useApp } from '../data/store';
import { startFlow } from '../logic/flow';
import { focus, useFocus } from '../logic/focus';
import { planDay } from '../logic/reminders';
import { currentStreak, hours, pct, statRange } from '../logic/stats';
import { evColor } from './Calendar';
import { Chip, Counter, Dizzy, go, GoalPicker, Info, Pearl, Pips, Ring, Sea, Tick, toast, useHold, useNow } from './common';
import { HabitModal } from './Habits';
import { HabitIcon } from './icons';

export function Home() {
  useApp();
  useFocus();
  const now = useNow();
  const { p, bind } = useHold(startFlow, 3000, () => go('/vao-hoc'));
  const [add, setAdd] = useState(false);
  const { todayTotal: total, todayDone: done, todayLeft: left } = app;
  const slot = app.nextFreeSlot();
  const plans = planDay(app, { inFocus: focus.active && app.profile.focusDnd });
  const nextTask = plans.find((x) => x.id === 'task' || x.id === 'later');
  const face = total && !left ? 'cheer' : (app.moodToday ?? 3) <= 2 ? 'gentle' : 'happy';
  const m = minOf(now);
  const line1 = focus.active ? 'Phiên Focus đang chạy.' : slot && slot[0] <= m + 5 ? `Bạn rảnh tới ${hhmm(slot[1])} đó.` : slot ? `Bạn rảnh từ ${hhmm(slot[0])}.` : 'Hôm nay vậy là đủ rồi.';
  const line2 = !total ? 'Thêm một việc nhỏ để bắt đầu nha.' : !left ? 'Xong hết việc hôm nay rồi!' : nextTask ? `Còn ${left} việc chưa làm. Mình nhắc lúc ${hhmm(nextTask.at)} nha.` : `Còn ${left} việc chưa làm.`;

  return (
    <>
      <Sea scene={app.scene} className="homesea" style={{ height: 210 }}>
        <div className="page flex g14" style={{ height: '100%', padding: '0 28px', alignItems: 'center' }}>
          <Dizzy face={face} size={112} wear={app.wear} bob />
          <div className="card" style={{ padding: '12px 18px', background: 'var(--scard)', color: 'var(--ink)', borderRadius: '18px 18px 18px 5px', maxWidth: 340, marginBottom: 30 }}>
            <b>{line1}</b>
            <div>{line2}</div>
          </div>
          <div className="flex g8 topbtns">
            {!app.moods[app.yesterdayK] && (
              <a className="btn" href="#/tam-trang" style={{ background: 'var(--scard)', color: 'var(--ink)' }}>
                Hôm qua thế nào?
              </a>
            )}
            <a className="ib" href="#/cai-dat" aria-label="Cài đặt" style={{ background: 'var(--scard)' }}>
              <Cog size={19} />
            </a>
          </div>
        </div>
      </Sea>
      <div className="page">
        <div className="head">
          <div>
            <p className="lbl">{longDate(app.today)}</p>
            <h1 className="ttl">
              {greeting(now)}
              {app.profile.name && `, ${app.profile.name}`}
            </h1>
          </div>
          {!focus.active && (
            <button className="btn b1 bL go" style={{ margin: 0, borderRadius: 999 }} {...bind}>
              <i style={{ transform: `scaleX(${p})` }} />
              <Timer size={19} />
              <span>Vào học · giữ 3 giây</span>
            </button>
          )}
        </div>
        {app.lowStreak3 && (
          <div className="card" style={{ background: 'var(--amberT)', padding: '14px 18px', marginBottom: 20 }}>
            Mấy hôm nay nặng nề ha. Hôm nay chỉ cần một việc nhỏ thôi. Cần người nghe: Tổng đài 111 (miễn phí, 24/7).
          </div>
        )}
        <div className="two">
          <div>
            <div className="card pad flex g14">
              <Ring value={total ? done / total : 0} size={76}>
                <b className="num" style={{ fontSize: 17 }}>
                  {done}/{total}
                </b>
              </Ring>
              <div className="grow">
                <h2 className="h2">{!total ? 'Chưa có việc nào hôm nay' : !left ? `Xong hết rồi! +${pearlText(pearlRule.perfect)} ngọc trai` : `Còn ${left} việc hôm nay`}</h2>
                <p className="mut">
                  {!app.profile.notifAllowed && left ? (
                    <>
                      Thông báo đang tắt, Dizzy chỉ nhắc khi bạn đang mở trang. <a href="#/cai-dat/nhac-nho">Bật thông báo</a>
                    </>
                  ) : !left ? (
                    'Nghỉ ngơi thôi.'
                  ) : nextTask ? (
                    `Dizzy sẽ nhắc lúc ${hhmm(nextTask.at)}, khi bạn rảnh`
                  ) : (
                    'Hôm nay không còn lời nhắc nào nữa'
                  )}
                </p>
              </div>
            </div>

            <section className="card">
              <div className="flex between" style={{ padding: '14px 12px 6px 18px' }}>
                <p className="lbl">Thói quen hôm nay</p>
                <button className="ib" aria-label="Thêm thói quen" title="Thêm thói quen" onClick={() => setAdd(true)}>
                  <Plus size={19} />
                </button>
              </div>
              {!app.todayHabits.length && (
                <p className="mut" style={{ padding: '4px 18px 18px' }}>
                  Chưa có thói quen cho hôm nay.
                </p>
              )}
              {app.todayHabits.map((h) => {
                const on = app.isTicked(h);
                const n = app.countOf(h);
                const many = h.goal > 1;
                return (
                  <div className="row" key={h.id}>
                    <span className="it">
                      <HabitIcon icon={h.icon} />
                    </span>
                    <div className="grow">
                      <b className={on ? 'strike' : ''}>{h.name}</b>
                      <div className="sm mut">
                        {many && (
                          <span className={on ? 'grn' : undefined} style={{ fontWeight: 700 }}>
                            {n}/{h.goal} {h.unit}
                            {(h.autoFocus || h.anchor || h.small) && ' · '}
                          </span>
                        )}
                        {h.autoFocus ? 'Tự tick khi xong 1 phiên Focus' : [h.anchor, h.small && `bản nhỏ: ${h.small}`].filter(Boolean).join(' · ')}
                      </div>
                      {many && <Pips n={n} goal={h.goal} />}
                    </div>
                    {many && n > 0 && !on && (
                      <button className="ib act" style={{ width: 32, height: 32 }} aria-label={`Bớt 1 ${h.unit}: ${h.name}`} title={`Bớt 1 ${h.unit}`} onClick={() => app.undoCount(h)}>
                        <Minus size={16} />
                      </button>
                    )}
                    {many ? <Counter n={n} goal={h.goal} unit={h.unit} label={h.name} onClick={() => app.toggleHabit(h)} /> : <Tick on={on} label={h.name} onClick={() => app.toggleHabit(h)} />}
                  </div>
                );
              })}
            </section>

            <Tasks />
          </div>

          <div>
            <Today now={m} reminders={plans.filter((x) => x.id === 'task' || x.id === 'later').slice(0, 1)} />
            <FocusPearls />
            <LastFocus />
            <Week />
          </div>
        </div>
      </div>
      {add && <HabitModal onClose={() => setAdd(false)} />}
    </>
  );
}

function Tasks() {
  const [title, setTitle] = useState('');
  const [due, setDue] = useState('today');
  const [mins, setMins] = useState<number | null>(null);
  const [many, setMany] = useState({ goal: 1, unit: '' });
  const tomorrow = keyOf(addDays(app.today, 1));
  const dueKey = due === 'today' ? app.todayK : due === 'tomorrow' ? tomorrow : due;
  const save = (e: React.FormEvent) => {
    e.preventDefault();
    const t = title.trim();
    if (!t) return;
    app.addTask({ id: newId(), title: t, dueKey, minutes: mins, doneAt: null, ...(many.goal > 1 && { goal: many.goal, unit: many.unit.trim() || 'lần', count: 0 }) });
    if (dueKey !== app.todayK) toast(`Đã thêm “${t}” cho ${dueKey === tomorrow ? 'ngày mai' : shortDate(parseKey(dueKey))}.`);
    setTitle('');
    setDue('today');
    setMins(null);
    setMany({ goal: 1, unit: '' });
  };
  const sub = (t: Task) =>
    t.doneAt
      ? `Xong lúc ${clock(new Date(t.doneAt))}`
      : t.dueKey < app.todayK
        ? t.dueKey === app.yesterdayK
          ? 'Quá hạn từ hôm qua'
          : `Quá hạn từ ${shortDate(parseKey(t.dueKey))}`
        : `Hạn hôm nay${t.minutes ? ` · khoảng ${t.minutes >= 60 ? `${t.minutes / 60} giờ` : `${t.minutes} phút`}` : ''}`;
  return (
    <section className="card" data-tour="tasks">
      <p className="lbl" style={{ padding: '18px 18px 10px' }}>
        Việc lẻ hôm nay
      </p>
      <form className="col g10" style={{ padding: '0 18px 14px' }} onSubmit={save}>
        <div className="flex g8">
          <input className="inp" value={title} maxLength={60} placeholder="Tên việc, ví dụ: Nộp bài tập Toán" aria-label="Tên việc lẻ" onChange={(e) => setTitle(e.target.value)} />
          <button className="btn b1" disabled={!title.trim()}>
            <Plus size={17} /> Thêm việc
          </button>
        </div>
        {title.trim() && (
          <div className="flex wrap g8 fade">
            <Chip on={due === 'today'} onClick={() => setDue('today')}>
              Hôm nay
            </Chip>
            <Chip on={due === 'tomorrow'} onClick={() => setDue('tomorrow')}>
              Ngày mai
            </Chip>
            <label className={`chip${due.includes('-') ? ' on' : ''}`} style={{ position: 'relative' }}>
              {due.includes('-') ? shortDate(parseKey(due)) : 'Chọn ngày'}
              <input
                type="date"
                aria-label="Chọn ngày"
                min={app.todayK}
                value={due.includes('-') ? due : ''}
                onClick={(e) => e.currentTarget.showPicker?.()}
                onChange={(e) => setDue(e.target.value || 'today')}
                style={{ position: 'absolute', inset: 0, opacity: 0, cursor: 'pointer', width: '100%' }}
              />
            </label>
            <span style={{ width: 8 }} />
            {[15, 30, 60].map((x) => (
              <Chip key={x} on={mins === x} onClick={() => setMins(mins === x ? null : x)}>
                {x === 60 ? '1 giờ' : `${x} phút`}
              </Chip>
            ))}
          </div>
        )}
        {title.trim() && (
          <div className="col g8 fade">
            <GoalPicker goal={many.goal} unit={many.unit} per="Cần làm" onChange={setMany} />
          </div>
        )}
      </form>
      {app.todayTasks.map((t) => {
        const goal = t.goal ?? 1;
        const unit = t.unit || 'lần';
        const n = app.taskCount(t);
        return (
          <div className="row" key={t.id} style={{ borderTop: '1px solid var(--line)' }}>
            <span className="it">
              <List size={18} />
            </span>
            <div className="grow">
              <b className={t.doneAt ? 'strike' : ''}>{t.title}</b>
              <div className={`sm ${!t.doneAt && t.dueKey < app.todayK ? 'red' : 'mut'}`}>
                {goal > 1 && (
                  <span className={t.doneAt ? 'grn' : undefined} style={{ fontWeight: 700 }}>
                    {n}/{goal} {unit} ·{' '}
                  </span>
                )}
                {sub(t)}
              </div>
              {goal > 1 && <Pips n={n} goal={goal} />}
            </div>
            <span className="act flex">
              {!t.doneAt && (
                <button className="ib" aria-label={`Dời sang mai: ${t.title}`} title="Dời sang mai" onClick={() => toast(`Đã dời “${t.title}” sang mai.`, app.postponeTask(t))}>
                  <CalendarClock size={18} />
                </button>
              )}
              <button className="ib" aria-label={`Xoá: ${t.title}`} title="Xoá" onClick={() => toast(`Đã xoá “${t.title}”.`, app.removeTask(t))}>
                <Trash2 size={18} />
              </button>
            </span>
            {goal > 1 && n > 0 && !t.doneAt && (
              <button className="ib act" style={{ width: 32, height: 32 }} aria-label={`Bớt 1 ${unit}: ${t.title}`} title={`Bớt 1 ${unit}`} onClick={() => app.undoTask(t)}>
                <Minus size={16} />
              </button>
            )}
            {goal > 1 ? <Counter n={n} goal={goal} unit={unit} label={t.title} onClick={() => app.toggleTask(t)} /> : <Tick on={!!t.doneAt} label={t.title} onClick={() => app.toggleTask(t)} />}
          </div>
        );
      })}
      <p className="sm mut" style={{ padding: '12px 18px 16px', borderTop: '1px solid var(--line)' }}>
        Không cần chọn giờ. Rê chuột lên một việc để dời sang mai hoặc xoá.
      </p>
    </section>
  );
}

function Today({ now, reminders }: { now: number; reminders: { at: number; open?: number }[] }) {
  const rows = [
    ...app.eventsOn(app.today).map((e) => ({ at: e.start, title: e.title, sub: `tới ${hhmm(e.end)}${e.place && ` · ${e.place}`}`, color: evColor(e.kind)[0], past: e.end <= now, bell: false })),
    ...reminders.map((r) => ({ at: r.at, title: `Dizzy nhắc: còn ${r.open} việc`, sub: '', color: 'var(--green)', past: false, bell: true })),
  ].sort((a, b) => a.at - b.at);
  return (
    <section className="card pad g10">
      <div className="flex between">
        <p className="lbl">Lịch hôm nay</p>
        <a className="link" href="#/lich">
          Mở lịch
        </a>
      </div>
      {!rows.length && <p className="mut">Hôm nay chưa có lịch nào.</p>}
      {rows.map((r, i) => (
        <div key={i} className="flex g10" style={{ opacity: r.past ? 0.5 : 1, alignItems: 'stretch' }}>
          <span className="num sm mut" style={{ width: 38, paddingTop: 2 }}>
            {hhmm(r.at)}
          </span>
          <span style={{ width: 3, borderRadius: 2, background: r.color, flex: 'none' }} />
          <div className="grow" style={r.bell ? { color: 'var(--green)' } : undefined}>
            <b>{r.title}</b>
            {r.sub && <div className="sm mut">{r.sub}</div>}
          </div>
        </div>
      ))}
      <Info icon={Bell}>Không nhắc trong giờ bận, lúc Focus và từ 22:00 đến 07:00.</Info>
    </section>
  );
}

/** Tiến độ tới phần thưởng Focus của ngày. */
function FocusPearls() {
  const { focusGoal, focusDay } = pearlRule;
  const m = app.focusMinutesOn();
  const paid = app.focusPaid.includes(app.todayK);
  return (
    <section className="card pad flex g14">
      <Ring value={Math.min(1, m / focusGoal)} size={56}>
        <Pearl size={20} />
      </Ring>
      <div className="grow">
        <p className="lbl">Focus hôm nay</p>
        <b>
          {m}/{focusGoal} phút
        </b>
        <p className="sm mut">{paid ? `Đã nhận +${pearlText(focusDay)} ngọc trai` : `Đủ ${focusGoal} phút được +${pearlText(focusDay)} ngọc trai`}</p>
      </div>
    </section>
  );
}

function LastFocus() {
  const l = app.focusLogs[app.focusLogs.length - 1];
  if (!l) return null;
  const at = new Date(l.start);
  const k = keyOf(dayOf(at));
  return (
    <section className="card pad g4">
      <p className="lbl">Phiên gần nhất</p>
      <b>
        {l.label} · {l.done} phút
      </b>
      <p className="sm mut">
        {k === app.todayK ? 'Hôm nay' : k === app.yesterdayK ? 'Hôm qua' : shortDate(at)} lúc {clock(at)}
        {l.pauses ? ` · quay lại học ${l.pauses} lần` : ''}
      </p>
    </section>
  );
}

function Week() {
  const r = statRange(app, monday(app.today), app.today);
  const cell = (v: string, l: string) => (
    <div className="grow">
      <b className="num" style={{ fontSize: 20 }}>
        {v}
      </b>
      <div className="sm mut">{l}</div>
    </div>
  );
  return (
    <section className="card pad g12">
      <p className="lbl">Tuần này</p>
      <div className="flex g10" style={{ alignItems: 'flex-start' }}>
        {cell(pct(r.rate), 'Hoàn thành')}
        {cell(`${currentStreak(app)}`, 'ngày liên tiếp')}
        {cell(hours(r.focusMinutes), 'giờ Focus')}
      </div>
      <a className="link" href="#/thoi-quen">
        Xem phân tích
      </a>
    </section>
  );
}
