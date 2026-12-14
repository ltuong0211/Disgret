// Thói quen: bảng tháng (chỉ tick hôm nay), tâm trạng tháng; Phân tích Tuần, Tháng, Năm.
import { Check, ChevronLeft, ChevronRight, Info as InfoIcon, Lock, Minus, Pencil, Plus, Sparkles, Trash2 } from 'lucide-react';
import { useState } from 'react';
import { addDays, keyOf, monday, parseKey, shortDate, wd, weekdayShort } from '../data/day';
import { type Habit, makeHabit } from '../data/models';
import { moodLabels } from '../data/options';
import { app, useApp } from '../data/store';
import { comments, currentStreak, daysTracked, hours, pct, rateOf, statRange, suggestion } from '../logic/stats';
import { Chip, Dizzy, Info, Modal, moodFaces, toast } from './common';
import { habitIcons } from './icons';

type Edit = { habit?: Habit; hint?: string };

export function Habits() {
  useApp();
  const [tab, setTab] = useState(0);
  const [month, setMonth] = useState(0);
  const [edit, setEdit] = useState<Edit | null>(null);
  const first = new Date(app.today.getFullYear(), app.today.getMonth() + month, 1);
  return (
    <div className="page">
      <div className="head">
        <div>
          <p className="lbl">Thói quen và thống kê</p>
          <div className="flex g6">
            <h1 className="ttl">{tab ? 'Phân tích' : `Tháng ${first.getMonth() + 1}, ${first.getFullYear()}`}</h1>
            {!tab && (
              <>
                <button className="ib" aria-label="Tháng trước" onClick={() => setMonth(month - 1)}>
                  <ChevronLeft size={20} />
                </button>
                <button className="ib" aria-label="Tháng sau" disabled={month >= 0} onClick={() => setMonth(month + 1)}>
                  <ChevronRight size={20} />
                </button>
              </>
            )}
          </div>
        </div>
        <div className="flex wrap g10">
          <div className="tabs">
            {['Bảng tháng', 'Phân tích'].map((l, i) => (
              <Chip key={l} on={tab === i} onClick={() => setTab(i)}>
                {l}
              </Chip>
            ))}
          </div>
          <button className="btn b1" onClick={() => setEdit({})}>
            <Plus size={17} /> Thêm thói quen
          </button>
        </div>
      </div>
      {tab ? (
        <Analytics onApply={setEdit} />
      ) : (
        <div className="stack">
          <Board first={first} onEdit={(habit) => setEdit({ habit })} />
          <MoodMonth key={keyOf(first)} first={first} />
        </div>
      )}
      {edit && <HabitModal {...edit} onClose={() => setEdit(null)} />}
    </div>
  );
}

const daysIn = (d: Date) => new Date(d.getFullYear(), d.getMonth() + 1, 0).getDate();

function Board({ first, onEdit }: { first: Date; onEdit: (h: Habit) => void }) {
  const days = Array.from({ length: daysIn(first) }, (_, i) => addDays(first, i));
  const last = days[days.length - 1];
  const stat = statRange(app, first, last);
  const habits = app.habits.filter((h) => h.startKey <= keyOf(last) && (!h.archived || stat.habits.some((x) => x.habit === h && x.done)));
  return (
    <section className="card pad g12">
      {!habits.length && <p className="mut">Tháng này chưa có thói quen. Bấm Thêm thói quen để tạo.</p>}
      {habits.length > 0 && (
        <div style={{ overflowX: 'auto' }} ref={(el) => void (el && (el.scrollLeft = keyOf(first).slice(0, 7) === app.todayK.slice(0, 7) ? app.today.getDate() * 27 - 200 : 0))}>
          <table className="board">
            <thead>
              <tr>
                <th className="name" style={{ fontSize: 12 }}>
                  Thói quen
                </th>
                {days.map((d) => (
                  <th key={d.getDate()} scope="col" style={keyOf(d) === app.todayK ? { color: 'var(--ink)', fontWeight: 800 } : undefined}>
                    {weekdayShort[wd(d) - 1]}
                    <br />
                    {d.getDate()}
                  </th>
                ))}
                <th>Đã làm</th>
              </tr>
            </thead>
            <tbody>
              {habits.map((h) => {
                const s = stat.habits.find((x) => x.habit === h);
                return (
                  <tr key={h.id}>
                    <th className="name" scope="row">
                      {h.archived ? (
                        <span className="mut">{h.name}</span>
                      ) : (
                        <button className="link" style={{ textDecoration: 'none', fontSize: 13.5 }} title="Sửa thói quen" onClick={() => onEdit(h)}>
                          {h.name}
                        </button>
                      )}
                    </th>
                    {days.map((d) => {
                      const k = keyOf(d);
                      const on = app.isTicked(h, k);
                      const n = h.goal > 1 && k === app.todayK ? app.countOf(h, k) : 0;
                      const due = h.days.includes(wd(d)) && k >= h.startKey;
                      const label = `${h.name}, ${shortDate(d)}: ${on ? 'đã làm' : n ? `${n}/${h.goal} ${h.unit}` : 'chưa làm'}`;
                      return (
                        <td key={k}>
                          {k === app.todayK && due && !h.archived ? (
                            <button className={`cell now${on ? ' yes' : ''}`} aria-pressed={on} aria-label={label} title={h.goal > 1 ? `Hôm nay ${n}/${h.goal} ${h.unit}, bấm để thêm 1` : 'Hôm nay, bấm để tick'} onClick={() => app.toggleHabit(h)} style={n && !on ? { background: `linear-gradient(to top, var(--greenT) ${(n / h.goal) * 100}%, transparent 0)`, color: 'var(--green)' } : undefined}>
                              {on ? <Check size={14} strokeWidth={3} /> : n > 0 && <b key={n} className="num cnt-n" style={{ fontSize: 11 }}>{n}</b>}
                            </button>
                          ) : !due && !on ? (
                            <div className="cell" style={{ background: 'none', color: 'var(--miss)' }} title="Không có lịch ngày này">
                              ·
                            </div>
                          ) : (
                            <div className={`cell${on ? ' yes' : k < app.todayK ? ' no' : ''}`} role="img" aria-label={label} title={label}>
                              {on && <Check size={14} strokeWidth={3} />}
                            </div>
                          )}
                        </td>
                      );
                    })}
                    <td className="num sm mut" style={{ whiteSpace: 'nowrap', textAlign: 'right', paddingLeft: 8 }}>
                      {s ? `${s.done}/${s.due}` : ''}
                    </td>
                  </tr>
                );
              })}
            </tbody>
          </table>
        </div>
      )}
      <div className="flex wrap g14 sm mut">
        {[
          ['yes', 'Đã làm'],
          ['no', 'Chưa làm'],
          ['', 'Chưa tới'],
          ['now', 'Hôm nay'],
        ].map(([c, l]) => (
          <span key={l} className="flex g6">
            <span className={`cell ${c}`} style={{ width: 16, minWidth: 16, height: 16, borderRadius: 5 }} /> {l}
          </span>
        ))}
        <span className="grow" />
        <span className="flex g6">
          <Lock size={14} /> Chỉ tick được hôm nay. Ngày khoá lúc 03:00 sáng hôm sau.
        </span>
      </div>
    </section>
  );
}

const moodColor = (v: number) => (v <= 2 ? 'var(--red)' : v === 3 ? 'var(--amber)' : 'var(--green)');

function MoodMonth({ first }: { first: Date }) {
  const n = daysIn(first);
  const ym = keyOf(first).slice(0, 8);
  const pts = Array.from({ length: n }, (_, i) => ({ d: i + 1, k: `${ym}${String(i + 1).padStart(2, '0')}` })).filter((x) => app.moods[x.k]);
  const [sel, setSel] = useState(pts[pts.length - 1]?.k);
  const asked = ym === app.todayK.slice(0, 8) ? app.today.getDate() - 1 : n;
  const x = (d: number) => 46 + ((d - 1) / (n - 1)) * 840;
  const y = (v: number) => 14 + ((5 - v) / 4) * 136;
  const m = sel ? app.moods[sel] : undefined;
  return (
    <section className="card pad g12">
      <div className="flex between wrap g8">
        <div>
          <h2 className="h2">Tâm trạng tháng {first.getMonth() + 1}</h2>
          <p className="sm mut">Mỗi sáng Dizzy hỏi về ngày hôm qua. Bấm một điểm để xem lý do bạn ghi.</p>
        </div>
        <a className="btn b2 sml" href="#/tam-trang">
          <Plus size={15} /> Ghi
        </a>
      </div>
      <div className="moodline">
      <svg viewBox="0 0 900 178" style={{ width: '100%', minHeight: 130 }} role="group" aria-label="Biểu đồ tâm trạng">
        {[1, 2, 3, 4, 5].map((v) => (
          <g key={v}>
            <line x1="46" x2="886" y1={y(v)} y2={y(v)} stroke="var(--line)" />
            {v % 2 === 1 && (
              <foreignObject x="4" y={y(v) - 14} width="28" height="28">
                <Dizzy face={moodFaces[v - 1]} size={28} />
              </foreignObject>
            )}
          </g>
        ))}
        {[1, 5, 10, 15, 20, 25, 30].filter((d) => d <= n).map((d) => (
          <text key={d} x={x(d)} y="174" fontSize="11" textAnchor="middle" fill="var(--ink2)">
            {d}
          </text>
        ))}
        {pts.slice(1).map((p, i) =>
          p.d - pts[i].d === 1 ? <line key={p.k} x1={x(pts[i].d)} y1={y(app.moods[pts[i].k].score)} x2={x(p.d)} y2={y(app.moods[p.k].score)} stroke="var(--ink)" strokeWidth="2" /> : null,
        )}
        {pts.map((p) => {
          const v = app.moods[p.k].score;
          return (
            <g
              key={p.k}
              role="button"
              tabIndex={0}
              aria-label={`${shortDate(parseKey(p.k))}: ${moodLabels[v - 1]}`}
              style={{ cursor: 'pointer' }}
              onClick={() => setSel(p.k)}
              onKeyDown={(e) => e.key === 'Enter' && setSel(p.k)}
            >
              <circle cx={x(p.d)} cy={y(v)} r="14" fill="transparent" />
              {p.k === sel && <circle cx={x(p.d)} cy={y(v)} r="10" fill={moodColor(v)} opacity=".28" />}
              <circle cx={x(p.d)} cy={y(v)} r="5.5" fill={moodColor(v)} />
            </g>
          );
        })}
      </svg>
      </div>
      {m && sel && (
        <div className="flex g10">
          <Dizzy face={moodFaces[m.score - 1]} size={34} />
          <div className="grow">
            <b>
              {shortDate(parseKey(sel))} · {moodLabels[m.score - 1]}
            </b>
            <div className="sm mut">{[m.reasons.join(', '), m.text && `“${m.text}”`].filter(Boolean).join(' · ') || 'Không ghi lý do'}</div>
          </div>
          <a className="ib" href={`#/tam-trang/${sel}`} aria-label="Sửa tâm trạng ngày này" title="Sửa">
            <Pencil size={17} />
          </a>
        </div>
      )}
      <p className="sm mut">
        Đã ghi {pts.length}/{asked} ngày.
      </p>
    </section>
  );
}

function Analytics({ onApply }: { onApply: (e: Edit) => void }) {
  const [range, setRange] = useState(0);
  const [offset, setOffset] = useState(0);
  const t = app.today;
  const span = (off: number): [Date, Date, string] => {
    if (range === 0) {
      const a = addDays(monday(t), off * 7);
      const b = addDays(a, 6);
      return [a, b, `${a.getDate()}/${a.getMonth() + 1} – ${b.getDate()}/${b.getMonth() + 1}`];
    }
    if (range === 1) {
      const a = new Date(t.getFullYear(), t.getMonth() + off, 1);
      return [a, new Date(a.getFullYear(), a.getMonth() + 1, 0), `Tháng ${a.getMonth() + 1}/${a.getFullYear()}`];
    }
    const a = new Date(t.getFullYear() + off, 0, 1);
    return [a, new Date(a.getFullYear(), 11, 31), `Năm ${a.getFullYear()}`];
  };
  const [from, to, label] = span(offset);
  const [pf, pt] = span(offset - 1);
  const r = statRange(app, from, to);
  const prev = statRange(app, pf, pt);
  const name = ['tuần', 'tháng', 'năm'][range];
  const tracked = daysTracked(app);
  const cmp = (now: number, old: number, fmt: (n: number) => string) => {
    if (!prev.due) return <span className="sm mut">Chưa có {name} trước để so</span>;
    const d = now - old;
    if (!d) return <span className="sm mut">Bằng {name} trước</span>;
    return (
      <span className={`sm ${d > 0 ? 'grn' : 'red'}`}>
        {d > 0 ? '↑' : '↓'} {fmt(Math.abs(d))} so với {name} trước
      </span>
    );
  };
  const bars: [string, ReturnType<typeof rateOf>][] =
    range === 0
      ? r.days.map((d) => [weekdayShort[wd(d.day) - 1], rateOf([d])])
      : range === 1
        ? Array.from({ length: Math.ceil(r.days.length / 7) }, (_, i) => [`Tuần ${i + 1}`, rateOf(r.days.slice(i * 7, i * 7 + 7))])
        : Array.from({ length: 12 }, (_, i) => [`T${i + 1}`, rateOf(r.days.filter((d) => d.day.getMonth() === i))]);
  const cs = comments(r, app.todayK);
  const sug = suggestion(r);
  const badge = (x: number) => (x >= 0.7 ? ['Vững', 'grn', 'var(--greenT)'] : x < 0.6 ? ['Cần chú ý', 'red', 'var(--redT)'] : ['Khá ổn', 'amb', 'var(--amberT)']);

  return (
    <div className="stack">
      <div className="flex wrap between g10">
        <div className="tabs">
          {['Tuần', 'Tháng', 'Năm'].map((l, i) => (
            <Chip
              key={l}
              on={range === i}
              onClick={() => {
                setRange(i);
                setOffset(0);
              }}
            >
              {l}
            </Chip>
          ))}
        </div>
        <div className="flex g4">
          <button className="ib" aria-label="Trước" onClick={() => setOffset(offset - 1)}>
            <ChevronLeft size={20} />
          </button>
          <b>{label}</b>
          <button className="ib" aria-label="Sau" disabled={offset >= 0} onClick={() => setOffset(offset + 1)}>
            <ChevronRight size={20} />
          </button>
        </div>
      </div>
      {tracked < 14 && (
        <section className="card pad flex wrap g14">
          <Dizzy face="think" size={90} />
          <div className="col g8" style={{ flex: '1 1 260px' }}>
            <h2 className="h2">Còn {14 - tracked} ngày nữa mới đủ dữ liệu</h2>
            <p className="mut">Dizzy cần 14 ngày để thấy nhịp của bạn rồi mới nhận xét. Đã có {tracked}/14 ngày.</p>
            <div className="prog" style={{ flex: 'none' }}>
              <i style={{ width: `${(tracked / 14) * 100}%`, background: 'var(--green)' }} />
            </div>
          </div>
        </section>
      )}
      {!r.due ? (
        <p className="mut">Không có số liệu trong {name} này.</p>
      ) : (
        <>
          <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fit,minmax(190px,1fr))', gap: 14 }}>
            {[
              ['Hoàn thành', pct(r.rate), cmp(Math.round(r.rate * 100), Math.round(prev.rate * 100), (n) => `${n}%`)],
              offset === 0 && range === 0
                ? ['Chuỗi hiện tại', `${currentStreak(app)} ngày`, <span className="sm mut">Dài nhất tuần này: {r.longestStreak} ngày</span>]
                : ['Chuỗi dài nhất', `${r.longestStreak} ngày`, cmp(r.longestStreak, prev.longestStreak, (n) => `${n} ngày`)],
              ['Ngày hoàn hảo', `${r.perfect} ngày`, cmp(r.perfect, prev.perfect, (n) => `${n} ngày`)],
              ['Tập trung', `${hours(r.focusMinutes)} giờ`, cmp(r.focusMinutes, prev.focusMinutes, (n) => `${hours(n)} giờ`)],
            ].map(([l, v, c], i) => (
              <div key={i} className="card" style={{ padding: 18 }}>
                <p className="lbl">{l}</p>
                <div className="num" style={{ fontSize: 28, fontWeight: 800, letterSpacing: '-.03em', margin: '4px 0' }}>
                  {v}
                </div>
                {c}
              </div>
            ))}
          </div>
          <div className="two">
            <div>
              <section className="card pad g14">
                <h2 className="h2">{['Độ hoàn thành theo thứ', 'Tỉ lệ hoàn thành theo tuần', 'Tỉ lệ hoàn thành 12 tháng'][range]}</h2>
                <div className="flex g8" style={{ alignItems: 'flex-end', height: 190 }}>
                  {bars.map(([l, b]) => (
                    <div key={l} className="col g4 grow" style={{ alignItems: 'center', justifyContent: 'flex-end', height: '100%' }} title={b.due ? `${l}: ${b.done}/${b.due} lượt` : `${l}: chưa có số liệu`}>
                      <span className="num" style={{ fontSize: 11.5, fontWeight: 700 }}>
                        {b.due ? pct(b.rate) : ''}
                      </span>
                      <div style={{ width: '100%', maxWidth: 56, height: Math.max(4, 130 * b.rate), borderRadius: 8, background: !b.due ? 'var(--cell)' : b.rate < 0.6 ? 'var(--amber)' : 'var(--green)' }} />
                      <span className="sm mut" style={{ whiteSpace: 'nowrap' }}>
                        {l}
                      </span>
                    </div>
                  ))}
                </div>
              </section>
              <section className="card">
                <h2 className="h2" style={{ padding: '18px 18px 8px' }}>
                  Chi tiết thói quen
                </h2>
                {r.habits.map((h) => {
                  const [l, c, bg] = badge(h.rate);
                  return (
                    <div className="row wrap" key={h.habit.id} style={{ borderTop: '1px solid var(--line)' }}>
                      <b style={{ flex: '1 1 150px' }}>{h.habit.name}</b>
                      <div className="prog" style={{ maxWidth: 160, minWidth: 60 }}>
                        <i style={{ width: pct(h.rate), background: h.rate < 0.6 ? 'var(--amber)' : 'var(--green)' }} />
                      </div>
                      <span className="num sm mut" style={{ width: 104, textAlign: 'right' }}>
                        {pct(h.rate)} · {h.done}/{h.due} ngày
                      </span>
                      <span className={`sm ${c}`} style={{ background: bg, padding: '3px 10px', borderRadius: 99, fontWeight: 700 }}>
                        {l}
                      </span>
                    </div>
                  );
                })}
              </section>
            </div>
            {tracked >= 14 && cs.length > 0 && (
              <section className="card pad g12">
                <div className="flex g10">
                  <Dizzy face="think" size={52} />
                  <h2 className="h2">Dizzy nhận xét</h2>
                </div>
                {cs.map((c) => (
                  <p key={c}>{c}</p>
                ))}
                {sug && (
                  <div className="col g10" style={{ background: 'var(--amberT)', borderRadius: 14, padding: 14 }}>
                    <span>
                      <b>Gợi ý:</b> {sug.text}
                    </span>
                    <button className="btn b1 sml" style={{ alignSelf: 'flex-start' }} onClick={() => onApply({ habit: sug.weekdaysOnly ? { ...sug.habit, days: [1, 2, 3, 4, 5] } : sug.habit, hint: sug.text })}>
                      Áp dụng
                    </button>
                  </div>
                )}
              </section>
            )}
          </div>
        </>
      )}
    </div>
  );
}

export function HabitModal({ habit, hint, onClose }: Edit & { onClose: () => void }) {
  const [h, set] = useState(() => structuredClone(habit ?? makeHabit({ name: '', startKey: app.todayK })));
  const up = (o: Partial<Habit>) => set({ ...h, ...o });
  const kind = h.days.length === 7 ? 0 : h.days.join() === '1,2,3,4,5' ? 1 : 2;
  const [custom, setCustom] = useState(kind === 2);
  const pick = (c: boolean, days: number[]) => {
    setCustom(c);
    up({ days });
  };
  const save = (e: React.FormEvent) => {
    e.preventDefault();
    const name = h.name.trim();
    if (!name) return;
    app.saveHabit(makeHabit({ ...h, name, anchor: h.anchor.trim(), small: h.small.trim(), unit: h.unit.trim() }));
    toast(habit ? 'Đã lưu.' : `Đã thêm “${name}”.`);
    onClose();
  };
  return (
    <Modal title={habit ? 'Sửa thói quen' : `Thêm thói quen tháng ${app.today.getMonth() + 1}`} onClose={onClose}>
      <form className="col g14" onSubmit={save}>
        {hint && <Info icon={Sparkles}>Gợi ý: {hint}</Info>}
        <label className="f">
          Tên
          <input className="inp" autoFocus maxLength={40} value={h.name} placeholder="Ví dụ: Đọc sách 20 phút" onChange={(e) => up({ name: e.target.value })} />
        </label>
        <label className="f">
          Làm sau việc gì
          <input className="inp" maxLength={40} value={h.anchor} placeholder="Ví dụ: Sau khi ăn trưa" onChange={(e) => up({ anchor: e.target.value })} />
        </label>
        <div className="col g8">
          <b style={{ fontSize: 13 }}>Lặp lại</b>
          <div className="flex wrap g8">
            <Chip on={!custom && kind === 0} onClick={() => pick(false, [1, 2, 3, 4, 5, 6, 7])}>
              Mỗi ngày
            </Chip>
            <Chip on={!custom && kind === 1} onClick={() => pick(false, [1, 2, 3, 4, 5])}>
              Ngày thường
            </Chip>
            <Chip on={custom} onClick={() => setCustom(true)}>
              Tự chọn
            </Chip>
          </div>
          {custom && (
            <div className="flex wrap g6">
              {weekdayShort.map((l, i) => {
                const d = i + 1;
                const on = h.days.includes(d);
                return (
                  <Chip key={l} on={on} onClick={() => (on ? h.days.length > 1 && up({ days: h.days.filter((x) => x !== d) }) : up({ days: [...h.days, d].sort() }))}>
                    {l}
                  </Chip>
                );
              })}
            </div>
          )}
        </div>
        <div className="col g8">
          <b style={{ fontSize: 13 }}>Cách đánh dấu</b>
          <div className="flex wrap g8">
            <Chip on={h.goal === 1} onClick={() => up({ goal: 1, unit: '' })}>
              Tick 1 lần
            </Chip>
            <Chip on={h.goal > 1} onClick={() => h.goal === 1 && up({ goal: 8, unit: h.unit || 'lần' })}>
              Đếm số lần
            </Chip>
          </div>
          {h.goal > 1 && (
            <div className="flex wrap g10">
              <span className="sm mut">Mỗi ngày</span>
              <div className="flex g6">
                <button type="button" className="ib c" style={{ width: 34, height: 34 }} aria-label="Bớt 1" disabled={h.goal <= 2} onClick={() => up({ goal: h.goal - 1 })}>
                  <Minus size={15} />
                </button>
                <b className="num" style={{ minWidth: 28, textAlign: 'center', fontSize: 16 }} aria-live="polite">
                  {h.goal}
                </b>
                <button type="button" className="ib c" style={{ width: 34, height: 34 }} aria-label="Thêm 1" disabled={h.goal >= 30} onClick={() => up({ goal: h.goal + 1 })}>
                  <Plus size={15} />
                </button>
              </div>
              <input className="inp" aria-label="Đơn vị" maxLength={12} value={h.unit} placeholder="ly, trang, lần" style={{ width: 120, height: 36 }} onChange={(e) => up({ unit: e.target.value })} />
              <span className="sm mut">Mỗi lần làm bấm 1 cái, đủ {h.goal} thì tính là xong.</span>
            </div>
          )}
        </div>
        <label className="f">
          Bản nhỏ khi bận
          <input className="inp" maxLength={40} value={h.small} placeholder="Ví dụ: Đọc 2 trang" onChange={(e) => up({ small: e.target.value })} />
        </label>
        <div className="col g8">
          <b style={{ fontSize: 13 }}>Biểu tượng</b>
          <div className="flex wrap g6">
            {Object.entries(habitIcons).map(([id, I]) => (
              <button type="button" key={id} className="it" aria-label={`Biểu tượng ${id}`} aria-pressed={h.icon === id} style={{ border: 0, cursor: 'pointer', ...(h.icon === id && { background: 'var(--pri)', color: 'var(--onpri)' }) }} onClick={() => up({ icon: id })}>
                <I size={18} />
              </button>
            ))}
          </div>
        </div>
        <label className="flex g10" style={{ cursor: 'pointer' }}>
          <input type="checkbox" checked={h.autoFocus} onChange={(e) => up({ autoFocus: e.target.checked })} />
          Tự tick khi xong 1 phiên Focus
        </label>
        {!habit && (
          <Info icon={InfoIcon}>
            Tính từ hôm nay ({app.today.getDate()}/{app.today.getMonth() + 1}). {h.goal > 1 ? `Ngày nào đủ ${h.goal} ${h.unit || 'lần'} thì ô ngày đó được tick.` : 'Mỗi ngày chỉ có tick hoặc trống.'}
          </Info>
        )}
        <div className="flex wrap g10">
          <button className="btn b1" disabled={!h.name.trim()}>
            {habit ? 'Lưu' : 'Thêm thói quen'}
          </button>
          <button type="button" className="btn b2" onClick={onClose}>
            Huỷ
          </button>
          {habit && (
            <button
              type="button"
              className="btn red"
              style={{ background: 'none', marginLeft: 'auto' }}
              onClick={() => {
                const old = app.habits.find((x) => x.id === h.id)!;
                app.saveHabit({ ...old, archived: true });
                toast(`Đã xoá “${old.name}”, lịch sử vẫn giữ.`, () => app.saveHabit(old));
                onClose();
              }}
            >
              <Trash2 size={16} /> Xoá, giữ lịch sử
            </button>
          )}
        </div>
      </form>
    </Modal>
  );
}
