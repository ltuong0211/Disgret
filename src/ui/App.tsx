// Khung trang: thanh bên, chọn màn theo địa chỉ, lớp phủ, lời nhắc nổi, hướng dẫn 3 bước.
import { Calendar as CalIcon, ChartNoAxesColumn, Cloud, House, Lock, Settings as Cog, ShoppingBag, Timer, TriangleAlert, X } from 'lucide-react';
import { useEffect, useLayoutEffect, useState } from 'react';
import { hhmm } from '../data/day';
import { app, useApp } from '../data/store';
import { pearlRule, pearlText } from '../data/options';
import { useAccount } from '../logic/account';
import { handlePayload, postponeNudge, setFlow, startFlow, useFlow } from '../logic/flow';
import { mmss, useFocus } from '../logic/focus';
import { staggerCards } from '../logic/ripple';
import { syncText } from './Account';
import { Calendar } from './Calendar';
import { Dizzy, go, Pearl, Toasts, useHold, useRoute } from './common';
import { FocusPage, PauseScreen } from './Focus';
import { Habits } from './Habits';
import { Home } from './Home';
import { MoodPage } from './Mood';
import { Onboarding } from './Onboarding';
import { Reel } from './Reel';
import { Settings } from './Settings';
import { Shop } from './Shop';

const nav = [
  ['/', House, 'Trang chủ'],
  ['/thoi-quen', ChartNoAxesColumn, 'Thói quen và thống kê'],
  ['/lich', CalIcon, 'Lịch'],
  ['/cua-hang', ShoppingBag, 'Cửa hàng Gret'],
  ['/cai-dat', Cog, 'Cài đặt'],
] as const;

/** Sáng, tối hoặc theo máy: gắn lớp màu lên thẻ html. */
function useTheme(mode: string) {
  const [, redraw] = useState(0);
  useLayoutEffect(() => {
    const mq = matchMedia('(prefers-color-scheme: dark)');
    const set = () => {
      const dark = mode === 'dark' || (mode === 'system' && mq.matches);
      document.documentElement.className = dark ? 'dk' : 'lt';
      redraw((x) => x + 1);
    };
    set();
    mq.addEventListener('change', set);
    return () => mq.removeEventListener('change', set);
  }, [mode]);
}

export function App() {
  useApp();
  const route = useRoute();
  const flow = useFlow();
  useTheme(app.profile.themeMode);
  const base = `/${route.split('/')[1] ?? ''}`;
  useEffect(() => void scrollTo(0, 0), [route]);
  useLayoutEffect(() => staggerCards(document.querySelector('.main')), [route]);

  if (!app.profile.onboarded)
    return (
      <>
        <Onboarding key="first" />
        <Toasts />
      </>
    );
  return (
    <>
      {base === '/lam-lai' ? (
        <Onboarding key="retake" retake />
      ) : (
        <div className="shell">
          <Side base={base} />
          <main className="main pagein" key={base}>
            {app.saveFailed && (
              <div className="card flex g10" role="alert" style={{ margin: 16, padding: 14, background: 'var(--redT)' }}>
                <TriangleAlert size={18} />
                <span>Trình duyệt không cho lưu dữ liệu (bộ nhớ đầy hoặc đang ở chế độ ẩn danh). Vào Cài đặt, mục Dữ liệu để xuất ra file.</span>
              </div>
            )}
            {base === '/vao-hoc' ? (
              <FocusPage />
            ) : base === '/thoi-quen' ? (
              <Habits />
            ) : base === '/lich' ? (
              <Calendar />
            ) : base === '/cua-hang' ? (
              <Shop />
            ) : base === '/cai-dat' ? (
              <Settings tab={route.split('/')[2] ?? ''} />
            ) : base === '/tam-trang' ? (
              <MoodPage key={route} dayKey={route.split('/')[2]} />
            ) : (
              <Home />
            )}
          </main>
        </div>
      )}
      {flow.nudge && !flow.overlay && <Nudge />}
      {app.profile.tourPending && base === '/' && !flow.overlay && <Tour />}
      {flow.overlay?.type === 'reel' && <Reel key={flow.overlay.clips[0].id} {...flow.overlay} />}
      {flow.overlay?.type === 'pause' && <PauseScreen {...flow.overlay} />}
      <Toasts />
    </>
  );
}

function Side({ base }: { base: string }) {
  const f = useFocus();
  const acc = useAccount();
  // Giữ 3 giây là vào luồng học; bấm nhanh thì mở trang Vào học.
  const { p, bind } = useHold(startFlow, 3000, () => go('/vao-hoc'));
  return (
    <aside className="side">
      <a href="#/" className="brand">
        <Dizzy face="happy" size={40} wear={app.wear} /> DisGret
      </a>
      <button className="btn b1 go" data-tour="go" aria-label={f.active ? 'Mở phiên đang chạy' : 'Vào học, giữ nút 3 giây'} {...(f.active ? { onClick: () => go('/vao-hoc') } : bind)}>
        <i style={{ transform: `scaleX(${p})` }} />
        <Timer size={20} />
        <span style={{ textAlign: 'left' }}>
          {f.active ? <b className="num">{mmss(f.left)}</b> : 'Vào học'}
          <small>{f.active ? (f.st.phase === 'rest' ? 'Đang nghỉ' : f.paused ? 'Đang tạm dừng' : 'Đang Focus') : 'Giữ nút 3 giây'}</small>
        </span>
      </button>
      <nav className="col g4" aria-label="Các trang">
        {nav.map(([to, Icon, label]) => (
          <a key={to} href={`#${to}`} className={`nv${base === to ? ' on' : ''}`} aria-current={base === to ? 'page' : undefined} data-tour={to === '/cai-dat' ? 'settings' : undefined}>
            <Icon size={19} />
            <span className="full">{label}</span>
            <span className="short" aria-hidden>
              {label.split(' ').slice(0, 2).join(' ')}
            </span>
          </a>
        ))}
      </nav>
      <div className="foot col g10" style={{ marginTop: 'auto', paddingTop: 16 }}>
        <div className="card flex g10" style={{ padding: 12 }}>
          <Pearl size={24} />
          <div>
            <b className="num">{pearlText(app.pearls)} ngọc trai</b>
            <div className="sm mut">+{pearlText(pearlRule.focusDay)} khi đủ {pearlRule.focusGoal} phút Focus mỗi ngày</div>
          </div>
        </div>
        <a href="#/cai-dat/tai-khoan" className="sm mut flex g6" style={{ padding: '0 6px' }}>
          {acc.session ? <Cloud size={13} /> : <Lock size={13} />} {acc.session ? syncText() : 'Dữ liệu ở trên máy này'}
        </a>
      </div>
    </aside>
  );
}

function Nudge() {
  const x = useFlow().nudge!;
  const label = x.payload === 'clip' ? 'Xem 1 clip' : x.payload === 'small' ? 'Làm bản nhỏ 10 phút' : x.payload === 'mood' ? 'Kể cho Dizzy' : '';
  return (
    <div className="card nudge" role="alertdialog" aria-label="Dizzy nhắc">
      <div className="flex g10" style={{ alignItems: 'flex-start' }}>
        <Dizzy face="notice" size={42} wear={app.wear} />
        <div className="grow">
          <div className="flex between">
            <b>Dizzy</b>
            <span className="sm mut">bây giờ</span>
          </div>
          <p>{x.body}</p>
        </div>
        <button className="ib" style={{ width: 30, height: 30, margin: -4 }} aria-label="Đóng" onClick={() => setFlow({ nudge: null })}>
          <X size={16} />
        </button>
      </div>
      <div className="flex wrap g8" style={{ marginTop: 10 }}>
        {label && (
          <button className="btn b1 sml" onClick={() => handlePayload(x)}>
            {label}
          </button>
        )}
        {x.open && x.payload === 'home' && (
          <button
            className="btn b1 sml"
            onClick={() => {
              setFlow({ nudge: null });
              go('/vao-hoc');
            }}
          >
            Vào học
          </button>
        )}
        {x.payload === 'small' && (
          <button className="btn b2 sml" onClick={() => postponeNudge(x)}>
            {x.later ? `Dời ${hhmm(x.later)}` : 'Dời sang mai'}
          </button>
        )}
      </div>
    </div>
  );
}

const tour = [
  ['go', 'Giữ nút này 3 giây để vào học', 'Bạn sẽ xem 3 clips động lực rồi chọn thời gian. Ngoài lời nhắc động lực, đây là chỗ duy nhất có clip.'],
  ['tasks', 'Thêm hoặc xoá việc ngay tại đây', 'Gõ tên việc rồi bấm Thêm việc. Không cần ghi giờ, Dizzy tự tìm giờ rảnh trong lịch để nhắc.'],
  ['settings', 'Cài đặt nằm ở đây', 'Đổi giọng Dizzy, mức nhắc, trang hay kéo bạn đi. Muốn xem lại hướng dẫn này: Cài đặt, mục Xem lại hướng dẫn.'],
];
function Tour() {
  const [i, setI] = useState(0);
  const [r, setR] = useState<DOMRect>();
  const [key, title, text] = tour[i];
  useLayoutEffect(() => {
    const el = document.querySelector(`[data-tour="${key}"]`);
    el?.scrollIntoView({ block: 'center' });
    const at = () => setR(el?.getBoundingClientRect());
    at();
    addEventListener('resize', at);
    addEventListener('scroll', at);
    return () => {
      removeEventListener('resize', at);
      removeEventListener('scroll', at);
    };
  }, [key]);
  const end = () => {
    app.profile.tourPending = false;
    app.changed();
  };
  if (!r) return null;
  // Đặt thẻ cạnh phải nếu đủ chỗ, không thì dưới, không thì trên.
  const w = Math.min(360, innerWidth - 32);
  const pos =
    r.right + w + 32 < innerWidth
      ? { left: r.right + 18, top: Math.min(Math.max(16, r.top), innerHeight - 240) }
      : r.bottom + 240 < innerHeight
        ? { left: Math.max(16, Math.min(r.left, innerWidth - w - 16)), top: r.bottom + 18 }
        : { left: Math.max(16, Math.min(r.left, innerWidth - w - 16)), top: Math.max(16, r.top - 230) };
  return (
    <>
      <div className="shield" />
      <div className="tour" style={{ left: r.left - 6, top: r.top - 6, width: r.width + 12, height: r.height + 12 }} />
      <div className="card tourcard col g10" role="dialog" aria-label={title} style={pos}>
        <div className="flex g10">
          <Dizzy face="wink" size={48} />
          <div>
            <p className="lbl">Hướng dẫn {i + 1}/3</p>
            <h2 className="h2">{title}</h2>
          </div>
        </div>
        <p className="mut">{text}</p>
        <div className="flex between">
          <button className="link" onClick={end}>
            Bỏ qua
          </button>
          <button key={i} className="btn b1 sml" autoFocus onClick={() => (i === 2 ? end() : setI(i + 1))}>
            {i === 2 ? 'Xong' : 'Tiếp'}
          </button>
        </div>
      </div>
    </>
  );
}
