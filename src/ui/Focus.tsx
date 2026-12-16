// Vào học: giữ 3 giây → 3 clips → chọn thời gian → đang học → xong phiên. Kèm khoảng dừng 10 giây.
import { BookOpen, Check, CirclePlay, CircleStop, Clock, ExternalLink, List, Minus, Pause, Play, Plus, Square, Timer } from 'lucide-react';
import { useEffect, useLayoutEffect, useRef, useState } from 'react';
import { clock } from '../data/day';
import { blockSites, labelOf, pearlRule, pearlText, sounds } from '../data/options';
import { app, useApp } from '../data/store';
import { feedback } from '../logic/clips';
import { clipThenBack, type PauseOverlay, setFlow, startFlow, useFlow } from '../logic/flow';
import { focus, mmss, useFocus } from '../logic/focus';
import { staggerCards } from '../logic/ripple';
import { intentionLine, pauseLine } from '../logic/voice';
import { Chip, Chips, Confirm, Dizzy, go, HoldButton, Pearl, resolveScene, Ring, Sea, Toggle, useNow } from './common';
import { HabitIcon } from './icons';

export function FocusPage() {
  useApp();
  const f = useFocus();
  const flow = useFlow();
  const view = f.active ? 'run' : f.st.phase === 'done' ? 'done' : flow.setup ? 'setup' : 'hold';
  useEffect(() => void scrollTo(0, 0), [view]);
  useLayoutEffect(() => staggerCards(document.querySelector('.main')), [view]);
  if (f.active) return <Run />;
  if (f.st.phase === 'done') return <Done />;
  return flow.setup ? <SetupPage /> : <Hold />;
}

function Hold() {
  const habits = app.todayHabits.filter((h) => !app.isTicked(h));
  const tasks = app.openTasks;
  return (
    <div className="page col" style={{ alignItems: 'center', textAlign: 'center', gap: 10, paddingTop: 52 }}>
      <p className="lbl">Vào học</p>
      <h1 className="ttl">Giữ nút 3 giây để bắt đầu</h1>
      <p className="mut" style={{ maxWidth: 480 }}>
        Thả tay là huỷ. Giữ đủ 3 giây, Dizzy chiếu 3 clips hợp với bạn rồi bạn chọn thời gian học.
      </p>
      <div style={{ margin: '26px 0 14px' }}>
        <HoldButton onDone={startFlow} icon={Timer} label="Giữ 3 giây" />
      </div>
      <p className="mut sm">Giữ chuột, hoặc chọn nút rồi giữ phím cách</p>
      <button className="link" onClick={() => setFlow({ setup: {} })}>
        Chọn thời gian luôn, không xem clip
      </button>
      {habits.length + tasks.length > 0 && (
        <div className="card" style={{ width: 'min(560px,100%)', marginTop: 28, textAlign: 'left', paddingTop: 16 }}>
          <p className="lbl" style={{ padding: '0 18px 6px' }}>
            Còn {app.todayLeft} việc hôm nay
          </p>
          {tasks.map((t) => (
            <div className="row" key={t.id}>
              <span className="it">
                <List size={18} />
              </span>
              <span className="grow">
                <b style={{ display: 'block' }}>{t.title}</b>
                <span className={`sm ${t.dueKey < app.todayK ? 'red' : 'mut'}`}>{t.dueKey < app.todayK ? 'Quá hạn' : 'Hạn hôm nay'}</span>
              </span>
            </div>
          ))}
          {habits.map((h) => (
            <div className="row" key={h.id}>
              <span className="it">
                <HabitIcon icon={h.icon} />
              </span>
              <span className="grow">
                <b style={{ display: 'block' }}>{h.name}</b>
                <span className="sm mut">{h.anchor}</span>
              </span>
            </div>
          ))}
        </div>
      )}
    </div>
  );
}

const Stepper = ({ value, onMinus, onPlus, less, more }: { value: number; onMinus?: () => void; onPlus?: () => void; less: string; more: string }) => (
  <div className="flex g8">
    <button type="button" className="ib c" aria-label={less} disabled={!onMinus} onClick={onMinus}>
      <Minus size={17} />
    </button>
    <b className="num" style={{ fontSize: 18, minWidth: 30, textAlign: 'center' }}>
      {value}
    </b>
    <button type="button" className="ib c" aria-label={more} disabled={!onPlus} onClick={onPlus}>
      <Plus size={17} />
    </button>
  </div>
);

function SetupPage() {
  const flow = useFlow();
  const now = useNow();
  const p = app.profile;
  const small = flow.setup?.minutes;
  const [s, set] = useState({
    minutes: small ?? p.focusMinutes,
    rounds: small ? 1 : p.rounds,
    breakMin: p.breakMinutes,
    sound: p.sound,
    pause: p.focusPause,
    dnd: p.focusDnd,
    water: p.focusWater,
  });
  const up = (o: Partial<typeof s>) => set({ ...s, ...o });
  const pre = flow.setup?.label;
  const labels = [...new Set([...(pre ? [pre] : []), ...app.todayHabits.filter((h) => h.autoFocus).map((h) => h.name), ...app.openTasks.map((t) => t.title)])].slice(0, 5);
  const [label, setLabel] = useState(labels[0] ?? 'Việc khác');
  const total = s.minutes * s.rounds + s.breakMin * (s.rounds - 1);

  const start = () => {
    // Bản nhỏ 10 phút chỉ dùng cho lần này, không ghi đè thời gian quen thuộc.
    if (!small) Object.assign(p, { focusMinutes: s.minutes, rounds: s.rounds });
    Object.assign(p, { breakMinutes: s.breakMin, sound: s.sound, focusPause: s.pause, focusDnd: s.dnd, focusWater: s.water });
    // Vào học trong 2 phút sau khi xem: các clip vừa xem được tính là hợp.
    if (flow.setup?.seenAt && Date.now() - flow.setup.seenAt < 2 * 60e3) flow.setup.seen?.forEach((c) => feedback(app.clips, c, 'focus'));
    app.changed();
    focus.start({ label, minutes: s.minutes, rounds: s.rounds, breakMin: s.breakMin, sound: s.sound });
    setFlow({ setup: null });
  };

  return (
    <div className="page" style={{ maxWidth: 1080 }}>
      <div className="head">
        <div>
          <p className="lbl">Phiên Focus</p>
          <h1 className="ttl">Học bao lâu?</h1>
        </div>
      </div>
      <div className="two">
        <div className="card pad g20">
          <div className="col g10">
            <p className="lbl">Thời gian</p>
            <div className="flex wrap g8">
              {[15, 25, 45, 60, 90].map((m) => (
                <Chip key={m} on={s.minutes === m} onClick={() => up({ minutes: m })}>
                  {m}
                </Chip>
              ))}
              <span style={{ width: 8 }} />
              <Stepper
                value={s.minutes}
                less="Bớt 5 phút"
                more="Thêm 5 phút"
                onMinus={s.minutes > 5 ? () => up({ minutes: s.minutes - 5 }) : undefined}
                onPlus={s.minutes < 180 ? () => up({ minutes: s.minutes + 5 }) : undefined}
              />
            </div>
          </div>
          <div className="col g10">
            <p className="lbl">Làm việc gì</p>
            <Chips opts={[...labels, 'Việc khác'].map((l) => ({ id: l, label: l }))} value={label} onPick={setLabel} />
          </div>
          <div className="flex wrap" style={{ gap: 28 }}>
            <div className="col g10">
              <p className="lbl">Nghỉ giữa các vòng</p>
              <Chips opts={[5, 10, 15].map((m) => ({ id: `${m}`, label: `${m} phút` }))} value={`${s.breakMin}`} onPick={(v) => up({ breakMin: +v })} />
            </div>
            <div className="col g10">
              <p className="lbl">Số vòng</p>
              <Stepper
                value={s.rounds}
                less="Bớt vòng"
                more="Thêm vòng"
                onMinus={s.rounds > 1 ? () => up({ rounds: s.rounds - 1 }) : undefined}
                onPlus={s.rounds < 6 ? () => up({ rounds: s.rounds + 1 }) : undefined}
              />
            </div>
          </div>
          <div className="col g10">
            <p className="lbl">Âm thanh nền</p>
            <Chips opts={sounds} value={s.sound} onPick={(sound) => up({ sound })} />
          </div>
          <div className="lines">
            <Toggle on={s.pause} onChange={(pause) => up({ pause })} title={`Dừng ${p.pauseSeconds} giây khi rời tab`} sub="Rời tab giữa giờ học rồi quay lại sẽ gặp khoảng dừng" />
            <Toggle on={s.dnd} onChange={(dnd) => up({ dnd })} title="Dizzy không nhắc trong phiên" sub="Các lời nhắc việc khác lùi lại sau phiên" />
            <Toggle on={s.water} onChange={(water) => up({ water })} title="Nhắc uống nước khi nghỉ" sub="Một thông báo lúc bắt đầu giờ nghỉ" />
          </div>
        </div>
        <div className="card pad g10">
          <p className="lbl">Tóm tắt</p>
          <div className="num">
            <b style={{ fontSize: 48, letterSpacing: '-.04em', lineHeight: 1 }}>{s.minutes}</b> phút
          </div>
          <p className="mut">
            {label}
            {s.rounds > 1 && ` · ${s.rounds} vòng · nghỉ ${s.breakMin} phút`}
          </p>
          <p className="mut sm">
            Tổng {total} phút · xong lúc {clock(new Date(now.getTime() + total * 60e3))}
          </p>
          <button className="btn b1 bL wide" onClick={start} autoFocus>
            <Play size={18} /> Bắt đầu {s.minutes} phút
          </button>
          <p className="mut sm">DisGret nhớ lựa chọn lần này cho lần sau.</p>
        </div>
      </div>
    </div>
  );
}

function Run() {
  const f = useFocus();
  const [ask, setAsk] = useState(false);
  const s = f.st;
  const rest = s.phase === 'rest';
  const white = resolveScene('day') !== 'day';
  const p = app.profile;
  const sites = blockSites.filter((b) => p.blocked.includes(b.id));
  const auto = app.todayHabits.find((h) => h.autoFocus && !app.isTicked(h));
  const paid = app.focusPaid.includes(app.todayK);
  const ringSize = Math.min(280, innerWidth - 64);
  return (
    <Sea
      calm
      className={`onsea${white ? ' w' : ''}`}
      style={{ minHeight: '100dvh', display: 'flex', flexDirection: 'column', alignItems: 'center', textAlign: 'center', padding: '6vh 20px 40px', gap: 6 }}
    >
      <p className="lbl">{rest ? `Đang nghỉ · sau đó vòng ${s.round + 1}/${s.rounds}` : `Đang Focus · vòng ${s.round}/${s.rounds}`}</p>
      <h1 className="ttl">{s.label}</h1>
      <p className="mut">{labelOf(sounds, s.sound)}</p>
      <Dizzy face={rest ? 'calm' : f.paused ? 'think' : 'happy'} size={112} wear={app.wear} bob style={{ margin: '10px 0 8px' }} />
      <Ring value={1 - f.left / f.phaseMs} size={ringSize} stroke={8} color="currentColor" track="color-mix(in srgb, currentColor 16%, transparent)" ms={1000}>
        <div className="num" role="timer" style={{ fontSize: ringSize * 0.27, fontWeight: 800, letterSpacing: '-.04em', lineHeight: 1 }}>
          {mmss(f.left)}
        </div>
        <p className="sm" style={{ fontWeight: 600, maxWidth: ringSize * 0.7, marginTop: 6 }}>
          {f.paused ? 'Đang tạm dừng' : `còn lại trong ${rest ? s.breakMin : s.minutes} phút · xong lúc ${clock(new Date(Date.now() + f.left))}`}
        </p>
      </Ring>
      <div className="flex g10 wrap" style={{ justifyContent: 'center', marginTop: 18 }}>
        <button className="btn bL" style={{ background: 'var(--scard)', color: 'var(--ink)' }} onClick={() => f.togglePause()}>
          {f.paused ? <Play size={18} /> : <Pause size={18} />} {f.paused ? 'Tiếp tục' : 'Tạm dừng'}
        </button>
        <button className="btn bL" style={{ background: '#1C2326', color: '#fff' }} onClick={() => setAsk(true)}>
          <Square size={16} /> Kết thúc
        </button>
      </div>
      <div className="card" style={{ background: 'var(--scardT)', color: 'var(--ink)', textAlign: 'left', padding: '14px 18px', width: 'min(560px,100%)', marginTop: 24 }}>
        <b>{rest ? 'Giờ nghỉ' : 'Trong lúc Focus'}</b>
        <p className="sm" style={{ marginTop: 2 }}>
          {rest
            ? 'Đứng dậy, vươn vai, uống nước. Vòng sau tự bắt đầu.'
            : `${p.focusDnd ? 'Dizzy không nhắc việc khác. ' : ''}${p.focusPause ? `Rời tab rồi quay lại sẽ gặp khoảng dừng ${p.pauseSeconds} giây. ` : ''}${paid ? 'Hôm nay đã nhận ngọc trai Focus' : `Hôm nay đủ ${pearlRule.focusGoal} phút Focus được +${pearlText(pearlRule.focusDay)} ngọc trai, đã có ${app.focusMinutesOn()} phút từ các phiên trước`}${auto ? `, “${auto.name}” tự được tick khi xong phiên` : ''}.`}
        </p>
        {!rest && p.focusPause && sites.length > 0 && (
          <details className="sm" style={{ marginTop: 8 }}>
            <summary style={{ cursor: 'pointer', fontWeight: 700 }}>Muốn mở trang giải trí?</summary>
            <p style={{ margin: '4px 0 8px' }}>Mở từ đây sẽ qua khoảng dừng trước, để đó là lựa chọn của bạn chứ không phải thói quen tay.</p>
            <div className="flex wrap g6">
              {sites.map((b) => (
                <Chip key={b.id} onClick={() => setFlow({ overlay: { type: 'pause', site: b } })}>
                  {b.name}
                </Chip>
              ))}
            </div>
          </details>
        )}
      </div>
      {ask && (
        <Confirm
          title="Kết thúc phiên?"
          text={`Bạn đã học ${f.studiedMin} phút. Kết thúc bây giờ thì số phút này vẫn được cộng vào ${pearlRule.focusGoal} phút Focus hôm nay.`}
          yes="Kết thúc"
          no="Học tiếp"
          onYes={() => f.finish(false)}
          onClose={() => setAsk(false)}
        />
      )}
    </Sea>
  );
}

function Done() {
  const { last } = focus.st;
  const ok = last.completed;
  const day = last.dayMinutes ?? 0;
  const missing = pearlRule.focusGoal - day;
  const stat = (v: string, l: string, pearl = false, d = 0) => (
    <div className="card col rise" style={{ flex: '1 1 120px', padding: 18, alignItems: 'center', ['--d' as string]: `${d}ms` }}>
      <b className="flex g6 num" style={{ fontSize: 26 }}>
        {pearl && <Pearl size={20} />}
        {v}
      </b>
      <span className="mut sm">{l}</span>
    </div>
  );
  return (
    <div className="page col" style={{ alignItems: 'center', textAlign: 'center', gap: 12, paddingTop: 48 }}>
      <Dizzy face={ok ? 'proud' : 'hug'} size={150} wear={app.wear} bob />
      <p className="lbl">{ok ? 'Xong phiên rồi' : 'Phiên đã dừng'}</p>
      <h1 className="ttl">{ok ? `${last.minutes} phút tập trung. Ngon lành!` : `Bạn đã học ${last.minutes} phút. Vậy cũng tính rồi.`}</h1>
      <div className="flex wrap g14" style={{ width: 'min(500px,100%)', marginTop: 10 }}>
        {stat(`${last.minutes}`, 'phút học')}
        {stat(last.pearls > 0 ? `+${pearlText(last.pearls)}` : '0', 'ngọc trai', true, 90)}
        {stat(`${app.todayLeft}`, 'việc còn lại', false, 160)}
      </div>
      <p className="mut">{missing > 0 ? `Hôm nay ${day}/${pearlRule.focusGoal} phút Focus. Thêm ${missing} phút nữa là được +${pearlText(pearlRule.focusDay)} ngọc trai.` : `Hôm nay đã đủ ${pearlRule.focusGoal} phút Focus.`}</p>
      {last.ticked.map((n) => (
        <div key={n} className="card flex g10" style={{ padding: '10px 16px' }}>
          <span className="ck on" style={{ width: 26, height: 26 }}>
            <Check size={14} strokeWidth={3} />
          </span>
          <span>
            Đã tự tick <b>{n}</b> cho hôm nay
          </span>
        </div>
      ))}
      <div className="flex wrap g10" style={{ marginTop: 14, justifyContent: 'center' }}>
        <button
          className="btn b1 bL"
          onClick={() => {
            focus.reset();
            go('/');
          }}
        >
          Về Trang chủ
        </button>
        <button
          className="btn b2 bL"
          onClick={() => {
            focus.reset();
            setFlow({ setup: {} });
          }}
        >
          Thêm một phiên
        </button>
      </div>
    </div>
  );
}

/** Khoảng dừng: hiện khi quay lại sau lúc rời tab, hoặc khi mở trang giải trí từ màn đang học. */
export function PauseScreen({ site, preview }: PauseOverlay) {
  useApp();
  const f = useFocus();
  const p = app.profile;
  const [left, setLeft] = useState(p.pauseSeconds);
  const seed = useRef(Math.floor(Date.now() / 1000));
  useEffect(() => {
    if (left <= 0) return;
    const t = setTimeout(() => setLeft(left - 1), 1000);
    return () => clearTimeout(t);
  }, [left]);

  const mins = preview ? p.focusMinutes : f.minutesLeft;
  const scene = resolveScene(p.pauseScene);
  const white = scene !== 'day';
  const scrim = white && scene !== 'night' && scene !== 'aurora';
  const close = () => setFlow({ overlay: null });
  const back = () => {
    if (!preview) {
      f.countPause();
      app.logPause();
    }
    close();
  };
  const allow = p.allowMinutes;
  const open = () => {
    if (!preview) {
      app.logPause();
      f.allowFor(allow < 0 ? f.minutesLeftInSession : allow);
      if (site) window.open(`https://${site.host}`, '_blank', 'noopener');
    }
    close();
  };
  const n = f.st.pauses + 1;
  const opt = (Icon: typeof Clock, title: string, sub: string, on: () => void, main = false) => (
    <button type="button" className="opt" style={main ? { background: 'var(--pri)', color: 'var(--onpri)', borderColor: 'transparent' } : { background: 'var(--sopt)' }} onClick={on}>
      <Icon size={20} />
      <span className="grow">
        <b>{title}</b>
        <span className="sm" style={{ opacity: 0.8 }}>
          {sub}
        </span>
      </span>
    </button>
  );
  return (
    <div role="dialog" aria-modal aria-label="Khoảng dừng" className="fade" style={{ position: 'fixed', inset: 0, zIndex: 100 }}>
      <Sea
        scene={p.pauseScene}
        calm
        scrim={scrim}
        className={`onsea${white ? ' w' : ''}`}
        style={{ height: '100%', overflow: 'hidden auto', display: 'grid', placeItems: 'center', padding: 24, textAlign: 'center' }}
      >
        {left > 0 ? (
          <div className="col" style={{ alignItems: 'center', gap: 8, maxWidth: 560 }}>
            <p className="lbl">Khoảng dừng · {site ? `bạn muốn mở ${site.name}` : 'bạn vừa rời tab'}</p>
            <div style={{ position: 'relative', isolation: 'isolate' }}>
              <span className="breath" aria-hidden />
              <div key={left} className="num count" style={{ fontSize: 'clamp(90px,16vh,150px)', fontWeight: 800, lineHeight: 1, letterSpacing: '-.05em', padding: '0 .2em' }}>
                {left}
              </div>
            </div>
            <span className="mut">giây</span>
            <b style={{ fontSize: 18, marginTop: 10 }}>{pauseLine(app.toneToday, mins)}</b>
            <span>Hít một hơi theo sóng. Hết {p.pauseSeconds} giây, bạn tự chọn.</span>
            <button className="btn bL" autoFocus style={{ marginTop: 16, background: 'var(--scard)', color: 'var(--ink)', boxShadow: 'var(--shadow)' }} onClick={back}>
              <BookOpen size={18} /> Quay lại học
            </button>
            <p className="card" style={{ marginTop: 18, padding: '12px 18px', fontStyle: 'italic', background: 'var(--scardT)', color: 'var(--ink)' }}>
              {intentionLine(p.pledge, mins, seed.current)}
            </p>
          </div>
        ) : (
          <div className="col" style={{ alignItems: 'center', gap: 14 }}>
            <div className="card col fade" style={{ width: 'min(460px,100%)', padding: 22, gap: 10, textAlign: 'left', background: 'var(--scard)', color: 'var(--ink)' }}>
              <div className="flex g12">
                <Dizzy face="gentle" size={64} wear={app.wear} />
                <div>
                  <p className="lbl" style={{ color: 'var(--ink2)' }}>
                    Hết {p.pauseSeconds} giây rồi
                  </p>
                  <h1 className="ttl" style={{ fontSize: 24 }}>
                    Bạn chọn nhé{p.name && `, ${p.name}`}
                  </h1>
                  <p className="sm" style={{ color: 'var(--ink2)' }}>
                    {n > 1 && !preview ? `Lần thứ ${n} trong phiên này. ` : ''}Không sao, quay lại được là giỏi rồi.
                  </p>
                </div>
              </div>
              {opt(BookOpen, 'Quay lại học', `Còn ${mins} phút, phiên vẫn chạy`, back, true)}
              {opt(CirclePlay, 'Xem 1 clip lấy động lực rồi quay lại học', 'Clip ngắn, xem xong vào lại phiên ngay', () => {
                if (preview) return close();
                f.countPause();
                app.logPause();
                clipThenBack();
              })}
              {opt(
                site ? ExternalLink : Clock,
                `${site ? `Mở ${site.name}` : 'Rời trang'} ${allow < 0 ? 'tới hết phiên' : `${allow} phút rồi quay lại`}`,
                allow < 0 ? 'Không dừng nữa trong phiên này' : `Phiên vẫn chạy, Dizzy gọi bạn sau ${allow} phút`,
                open,
              )}
              {opt(CircleStop, 'Kết thúc phiên', preview ? 'Vẫn tính số phút đã học' : `Tính ${f.studiedMin} phút đã học`, () => {
                close();
                if (preview) return;
                app.logPause();
                f.finish(false);
                go('/vao-hoc');
              })}
            </div>
            <span className="sm" style={{ color: '#fff' }}>Dizzy chỉ biết bạn rời tab bao lâu, không biết bạn xem gì.</span>
          </div>
        )}
      </Sea>
    </div>
  );
}
