// Thành phần dùng chung: Dizzy, biển, nút giữ, lựa chọn, hộp thoại, thông báo nhỏ.
import { Check, type LucideIcon, Minus, Plus } from 'lucide-react';
import { type CSSProperties, type ReactNode, useEffect, useRef, useState, useSyncExternalStore } from 'react';
import { app, useApp, type Wear } from '../data/store';
import type { Opt } from '../data/options';
import { accessoryArt, sceneFx, sceneSky } from './art';

// ---------- Dizzy ----------

const faces = import.meta.glob<string>('../assets/dizzy/*.svg', { query: '?raw', import: 'default', eager: true });
export type Face = 'happy' | 'cheer' | 'sad' | 'calm' | 'excited' | 'worried' | 'wink' | 'ask' | 'proud' | 'hug' | 'reel' | 'gentle' | 'notice' | 'think';
export const moodFaces: Face[] = ['sad', 'worried', 'calm', 'happy', 'excited'];
export const lureColors: Record<string, string> = { gold: '#FFD166', coral: '#FF8FB1', jade: '#6EE7C8', violet: '#B79CFF' };

const uri = (svg: string) => `data:image/svg+xml,${encodeURIComponent(svg)}`;

function dress(svg: string, w: Wear) {
  const lure = lureColors[w.lure ?? 'gold'] ?? lureColors.gold;
  const art = (k?: string) => (k ? (accessoryArt[k] ?? '') : '');
  let add = art(w.neck) + art(w.eyes);
  // Cần đèn lồng luôn nằm trên mũ, trừ nơ cài bên cạnh.
  if (w.hat && w.hat !== 'bow')
    add +=
      art(w.hat) +
      `<path d="M64 46 C62 26 72 18 86 22" stroke="#3B4FC4" stroke-width="4.6" fill="none" stroke-linecap="round"/><circle cx="86" cy="23" r="9.5" fill="${lure}"/><circle cx="83" cy="20" r="3" fill="#fff" opacity=".7"/>`;
  if (w.hat === 'bow') add += art('bow');
  return svg.replaceAll('#FFD166', lure).replace(/<\/svg>\s*$/, `${add}</svg>`);
}
const cache = new Map<string, string>();
export function Dizzy({ face = 'happy', size = 110, wear, bob, style }: { face?: Face; size?: number; wear?: Wear; bob?: boolean; style?: CSSProperties }) {
  const w = wear ?? {};
  const key = [face, w.hat, w.eyes, w.neck, w.lure].join();
  let src = cache.get(key);
  if (!src) cache.set(key, (src = uri(dress(faces[`../assets/dizzy/${face}.svg`], w))));
  return <img src={src} width={size} height={size} alt="" className={bob ? 'bob' : undefined} style={{ flex: 'none', display: 'block', ...style }} />;
}

export const Pearl = ({ size = 20 }: { size?: number }) => (
  <svg width={size} height={size} viewBox="0 0 20 20" aria-hidden>
    <circle cx="10" cy="10" r="9" fill="#EAF3FF" stroke="#6F9AD3" />
    <circle cx="7" cy="7" r="2.6" fill="#fff" />
    <circle cx="12.5" cy="13" r="1.6" fill="#B9D3F2" />
  </svg>
);

// ---------- Biển ----------

const waves: Record<string, string[]> = {
  day: ['#6AA3C1', '#3F7FA3', '#265F82'], tet: ['#6AA3C1', '#3F7FA3', '#265F82'], night: ['#1E4660', '#173A52', '#0F2A3D'], rain: ['#6F8D9C', '#587887', '#405F6E'],
  sunset: ['#E89A8A', '#C06D80', '#8A4A6E'], forest: ['#8DB3A6', '#6A978A', '#4E7A6E'], aurora: ['#1C3F66', '#163353', '#0E2440'],
};
const svgBox = (body: string, w = 390, extra = '') => `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ${w} 240" width="${w}" height="240" ${extra}>${body}</svg>`;
/** Cảnh gốc nằm mép phải; bên trái là bản soi gương (bỏ mặt trời, trăng) để lấp màn rộng mà không méo hình. */
const skyOf = (scene: string) => {
  const art = sceneSky[scene];
  const noSun = art.replace(/<circle cx="(330|322|195)" cy="(48|50|42|140)" r="(4|2\d|48)"[^>]*><\/circle>/g, '');
  const tile = `<g transform="translate(390 0) scale(-1 1)">${noSun}</g><g transform="translate(390 0)">${noSun}</g>`;
  return `url("${uri(svgBox(art))}"),url("${uri(svgBox(tile, 780))}")`;
};
// Sóng hình sin, 4 chu kỳ trên bề ngang gấp đôi nên trượt 50% là khớp.
const wavePath = (y: number, amp: number) => {
  let d = `M0 100 L0 ${y}`;
  for (let x = 0; x <= 400; x += 5) d += ` L${x} ${(y + Math.sin((x / 400) * 8 * Math.PI) * amp).toFixed(2)}`;
  return `${d} L400 100 Z`;
};
const skies = new Map<string, string>();

export const isDark = () => document.documentElement.classList.contains('dk');
/** Nền sáng ban ngày dùng chữ đậm, các cảnh khác dùng chữ trắng. */
export const resolveScene = (scene: string) => (scene === 'day' && isDark() ? 'night' : sceneSky[scene] ? scene : 'day');

export function Sea({ scene = 'day', calm, scrim, children, className = '', style }: { scene?: string; calm?: boolean; scrim?: boolean; children?: ReactNode; className?: string; style?: CSSProperties }) {
  useApp();
  const s = resolveScene(scene);
  if (!skies.has(s)) skies.set(s, skyOf(s));
  const cols = waves[s];
  return (
    <div className={`sea ${className}`} style={style}>
      <div className="bg" style={{ backgroundImage: skies.get(s) }} />
      {cols && (
        <div className="waves" aria-hidden>
          {[59, 69, 82.5].map((y, i) => (
            <svg key={y} viewBox="0 0 400 100" preserveAspectRatio="none" className={i % 2 ? 'sea-w2' : 'sea-w'}>
              <path d={wavePath(y, calm ? [2, 2.6, 1.4][i] : [3, 4, 2.4][i])} fill={cols[i]} />
            </svg>
          ))}
        </div>
      )}
      {sceneFx[s] && <div className="fx" style={{ backgroundImage: `url("${uri(svgBox(sceneFx[s]))}")` }} />}
      {scrim && <div className="scrim" />}
      {children}
    </div>
  );
}

// ---------- Vòng tiến độ, nút giữ ----------

export function Ring({ value, size = 72, stroke = 7, color = 'var(--green)', track = 'var(--cell)', ms = 500, children }: { value: number; size?: number; stroke?: number; color?: string; track?: string; ms?: number; children?: ReactNode }) {
  const r = (size - stroke) / 2;
  const c = 2 * Math.PI * r;
  // ms = 0: vẽ thẳng theo giá trị (nút giữ tự chạy từng khung hình). Còn lại: chạy từ 0 lên lúc mới hiện, rồi trượt tới giá trị mới.
  const [shown, setShown] = useState(ms ? 0 : value);
  useEffect(() => {
    if (!ms) return;
    const f = requestAnimationFrame(() => setShown(value));
    return () => cancelAnimationFrame(f);
  }, [value, ms]);
  const v = Math.max(0, Math.min(1, ms ? shown : value));
  return (
    <div style={{ position: 'relative', width: size, height: size, flex: 'none', display: 'grid', placeItems: 'center' }}>
      <svg width={size} height={size} style={{ position: 'absolute', transform: 'rotate(-90deg)' }} aria-hidden>
        <circle cx={size / 2} cy={size / 2} r={r} fill="none" stroke={track} strokeWidth={stroke} />
        <circle
          cx={size / 2}
          cy={size / 2}
          r={r}
          fill="none"
          stroke={color}
          strokeWidth={stroke}
          strokeLinecap="round"
          strokeDasharray={c}
          strokeDashoffset={c * (1 - v)}
          style={{ opacity: v > 0 ? 1 : 0, transition: ms ? `stroke-dashoffset ${ms}ms ${ms >= 1000 ? 'linear' : 'cubic-bezier(.33,1,.68,1)'}, opacity 120ms` : undefined }}
        />
      </svg>
      <div style={{ position: 'relative', textAlign: 'center' }}>{children}</div>
    </div>
  );
}

/** Giữ đủ ms thì gọi onDone, thả sớm là huỷ. Dùng được chuột, cảm ứng, phím cách, Enter.
 *  onTap: bấm nhanh. Trình đọc màn hình chỉ bấm được, không giữ được, nên cũng đi vào onTap. */
export function useHold(onDone: () => void, ms = 3000, onTap?: () => void) {
  const [p, setP] = useState(0);
  const raf = useRef(0);
  const t0 = useRef(0);
  const done = useRef(onDone);
  done.current = onDone;
  const start = () => {
    if (t0.current) return;
    cancelAnimationFrame(raf.current);
    // Đang lùi dở mà bấm lại: giữ tiếp từ chỗ đang dừng.
    t0.current = performance.now() - pRef.current * ms;
    const step = (t: number) => {
      const v = Math.max(0, (t - t0.current) / ms);
      if (v >= 1) {
        cancel(true);
        navigator.vibrate?.(30);
        done.current();
      } else {
        setP(v);
        raf.current = requestAnimationFrame(step);
      }
    };
    raf.current = requestAnimationFrame(step);
  };
  const pRef = useRef(0);
  pRef.current = p;
  const cancel = (snap = false) => {
    cancelAnimationFrame(raf.current);
    const held = t0.current ? performance.now() - t0.current : 0;
    t0.current = 0;
    const from = pRef.current;
    if (snap || !from || matchMedia('(prefers-reduced-motion: reduce)').matches) {
      setP(0);
      return held;
    }
    // Lùi nhanh gấp đôi lúc giữ: thả tay thì phản hồi phải gọn.
    const back0 = performance.now();
    const dur = Math.min(450, (from * ms) / 2);
    const step = (t: number) => {
      const v = from * (1 - Math.min(1, (t - back0) / dur));
      setP(v);
      if (v > 0) raf.current = requestAnimationFrame(step);
    };
    raf.current = requestAnimationFrame(step);
    return held;
  };
  const release = () => {
    const held = cancel();
    if (held > 0 && held < 350) onTap?.();
  };
  useEffect(() => () => cancelAnimationFrame(raf.current), []);
  const isKey = (k: string) => k === ' ' || k === 'Enter';
  return {
    p,
    bind: {
      onPointerDown: (e: React.PointerEvent) => e.button === 0 && start(),
      onPointerUp: release,
      onPointerLeave: () => void cancel(),
      onPointerCancel: () => void cancel(),
      onContextMenu: (e: React.MouseEvent) => e.preventDefault(),
      onKeyDown: (e: React.KeyboardEvent) => {
        if (!isKey(e.key)) return;
        e.preventDefault();
        if (!e.repeat) start();
      },
      onKeyUp: (e: React.KeyboardEvent) => {
        if (!isKey(e.key)) return;
        e.preventDefault();
        release();
      },
      onBlur: () => void cancel(),
      onClick: (e: React.MouseEvent) => e.detail === 0 && (onTap ?? done.current)(),
    },
  };
}

export function HoldButton({ onDone, ms, size = 190, icon: Icon, label }: { onDone: () => void; ms?: number; size?: number; icon: LucideIcon; label: string }) {
  const { p, bind } = useHold(onDone, ms);
  return (
    <button className="hold" style={{ width: size, height: size }} {...bind}>
      <Ring value={p} size={size} stroke={10} track="var(--line)" ms={0} />
      <span className="core" style={{ transform: `scale(${1 - p * 0.05})` }}>
        <Icon size={size * 0.24} />
        {label}
      </span>
    </button>
  );
}

// ---------- Lựa chọn ----------

export const Chip = ({ on, onClick, children, label }: { on?: boolean; onClick?: () => void; children: ReactNode; label?: string }) => (
  <button type="button" className={`chip${on ? ' on' : ''}`} aria-pressed={on} aria-label={label} onClick={onClick}>
    {children}
  </button>
);
export const Chips = ({ opts, value, onPick }: { opts: Opt[]; value: string | string[]; onPick: (id: string) => void }) => (
  <div className="flex wrap g8">
    {opts.map((o) => (
      <Chip key={o.id} on={Array.isArray(value) ? value.includes(o.id) : value === o.id} onClick={() => onPick(o.id)}>
        {o.label}
      </Chip>
    ))}
  </div>
);
export const OptRow = ({ on, title, sub, onClick, right }: { on: boolean; title: string; sub?: string; onClick: () => void; right?: ReactNode }) => (
  <button type="button" className={`opt${on ? ' on' : ''}`} aria-pressed={on} onClick={onClick}>
    <span className="rd">
      <Check size={14} strokeWidth={3} />
    </span>
    <span className="grow">
      <b>{title}</b>
      {sub && <span className="sm mut">{sub}</span>}
    </span>
    {right}
  </button>
);
export const Toggle = ({ on, onChange, title, sub, disabled }: { on: boolean; onChange?: (v: boolean) => void; title: string; sub?: string; disabled?: boolean }) => (
  <div className="flex g14" style={{ padding: '12px 0' }}>
    <div className="grow">
      <b>{title}</b>
      {sub && <div className="sm mut">{sub}</div>}
    </div>
    <button type="button" role="switch" aria-checked={on} aria-label={title} disabled={disabled} className={`tg${on ? ' on' : ''}`} onClick={() => onChange?.(!on)} />
  </div>
);
export const Tick = ({ on, label, onClick }: { on: boolean; label: string; onClick: () => void }) => (
  <button type="button" className={`ck${on ? ' on' : ''}`} aria-pressed={on} aria-label={`${on ? 'Bỏ tick' : 'Tick'}: ${label}`} onClick={onClick}>
    <Check size={16} strokeWidth={3} />
  </button>
);
/** Nút đếm của thói quen nhiều lần: vòng đầy dần theo số lần, bấm +1, đủ thì thành dấu ✓. */
export const Counter = ({ n, goal, unit, label, onClick }: { n: number; goal: number; unit: string; label: string; onClick: () => void }) => {
  const full = n >= goal;
  return (
    <button
      type="button"
      className={`cnt${full ? ' on' : ''}`}
      aria-label={full ? `Đã đủ ${goal} ${unit}: ${label}. Bấm để làm lại từ đầu` : `Thêm 1 ${unit}: ${label}, đang ${n}/${goal}`}
      title={full ? 'Đủ rồi. Bấm để làm lại từ đầu' : `Thêm 1 ${unit}`}
      onClick={onClick}
    >
      <Ring value={n / goal} size={40} stroke={4} ms={320}>
        {full ? <Check size={16} strokeWidth={3} /> : <b key={n} className="num cnt-n">{n === 0 ? <Plus size={16} strokeWidth={2.6} /> : n}</b>}
      </Ring>
    </button>
  );
};
/** Thanh tiến độ chia ô, mỗi ô là một lần. */
export const Pips = ({ n, goal }: { n: number; goal: number }) => (
  <div className="pips" aria-hidden>
    {Array.from({ length: goal }, (_, i) => (
      <i key={i} className={i < n ? 'on' : undefined} />
    ))}
  </div>
);
/** Chọn tick một lần hay đếm số lần, kèm số lần và đơn vị. */
export const GoalPicker = ({ goal, unit, per, onChange }: { goal: number; unit: string; per: string; onChange: (o: { goal: number; unit: string }) => void }) => (
  <>
    <div className="flex wrap g8">
      <Chip on={goal === 1} onClick={() => onChange({ goal: 1, unit: '' })}>
        Tick 1 lần
      </Chip>
      <Chip on={goal > 1} onClick={() => goal === 1 && onChange({ goal: 8, unit: unit || 'lần' })}>
        Đếm số lần
      </Chip>
    </div>
    {goal > 1 && (
      <div className="flex wrap g10">
        <span className="sm mut">{per}</span>
        <div className="flex g6">
          <button type="button" className="ib c" style={{ width: 34, height: 34 }} aria-label="Bớt 1" disabled={goal <= 2} onClick={() => onChange({ goal: goal - 1, unit })}>
            <Minus size={15} />
          </button>
          <b className="num" style={{ minWidth: 28, textAlign: 'center', fontSize: 16 }} aria-live="polite">
            {goal}
          </b>
          <button type="button" className="ib c" style={{ width: 34, height: 34 }} aria-label="Thêm 1" disabled={goal >= 30} onClick={() => onChange({ goal: goal + 1, unit })}>
            <Plus size={15} />
          </button>
        </div>
        <input className="inp" aria-label="Đơn vị" maxLength={12} value={unit} placeholder="ly, trang, lần" style={{ width: 120, height: 36 }} onChange={(e) => onChange({ goal, unit: e.target.value })} />
        <span className="sm mut">Mỗi lần làm bấm 1 cái, đủ {goal} thì tính là xong.</span>
      </div>
    )}
  </>
);
export const Info = ({ icon: Icon, children, style }: { icon: LucideIcon; children: ReactNode; style?: CSSProperties }) => (
  <div className="info" style={style}>
    <Icon size={15} />
    <span>{children}</span>
  </div>
);
/** Bật hoặc tắt một mục trong danh sách chọn nhiều, có giới hạn. */
export const toggleIn = (list: string[], id: string, max = Infinity) => {
  if (list.includes(id)) return list.filter((x) => x !== id);
  if (list.length >= max) {
    toast(`Chọn tối đa ${max}. Bỏ một lựa chọn để đổi.`);
    return list;
  }
  return [...list, id];
};

// ---------- Hộp thoại ----------

export function Modal({ onClose, title, children, width }: { onClose: () => void; title: string; children: ReactNode; width?: number }) {
  const ref = useRef<HTMLDialogElement>(null);
  useEffect(() => {
    const d = ref.current!;
    d.showModal();
    return () => d.close();
  }, []);
  return (
    <dialog
      ref={ref}
      aria-label={title}
      style={width ? { width: `min(${width}px, calc(100vw - 32px))` } : undefined}
      onCancel={(e) => {
        if (e.target !== e.currentTarget) return;
        e.preventDefault();
        onClose();
      }}
      onPointerDown={(e) => e.target === e.currentTarget && onClose()}
    >
      <div className="body">
        <h2 className="h2">{title}</h2>
        {children}
      </div>
    </dialog>
  );
}
export function Confirm({ title, text, yes, no = 'Huỷ', danger, onYes, onClose }: { title: string; text: string; yes: string; no?: string; danger?: boolean; onYes: () => void; onClose: () => void }) {
  return (
    <Modal title={title} onClose={onClose} width={420}>
      <p className="mut">{text}</p>
      <div className="flex g8 wrap">
        <button
          className="btn b1"
          style={danger ? { background: 'var(--red)', color: '#fff' } : undefined}
          onClick={() => {
            onClose();
            onYes();
          }}
        >
          {yes}
        </button>
        <button className="btn b2" onClick={onClose}>
          {no}
        </button>
      </div>
    </Modal>
  );
}

// ---------- Thông báo nhỏ ----------

type ToastItem = { id: number; text: string; undo?: () => void; out?: boolean };
let items: ToastItem[] = [];
const subs = new Set<() => void>();
const setItems = (v: ToastItem[]) => {
  items = v;
  subs.forEach((f) => f());
};
export function toast(text: string, undo?: () => void) {
  const id = Date.now() + Math.random();
  setItems([...items.slice(-1), { id, text, undo }]);
  setTimeout(() => dismiss(id), undo ? 6000 : 3500);
}
function dismiss(id: number) {
  if (!items.some((x) => x.id === id && !x.out)) return;
  setItems(items.map((x) => (x.id === id ? { ...x, out: true } : x)));
  setTimeout(() => setItems(items.filter((x) => x.id !== id)), 200);
}
export function Toasts() {
  const list = useSyncExternalStore(
    (f) => (subs.add(f), () => void subs.delete(f)),
    () => items,
  );
  return (
    <div className="toasts" role="status">
      {list.map((x) => (
        <div key={x.id} className={`toast${x.out ? ' out' : ''}`}>
          {x.text}
          {x.undo && (
            <button
              onClick={() => {
                x.undo!();
                dismiss(x.id);
              }}
            >
              Hoàn tác
            </button>
          )}
        </div>
      ))}
    </div>
  );
}

// ---------- Điều hướng ----------

export const go = (path: string) => {
  location.hash = path;
};
export const useRoute = () =>
  useSyncExternalStore(
    (f) => (addEventListener('hashchange', f), () => removeEventListener('hashchange', f)),
    () => decodeURIComponent(location.hash.slice(1)) || '/',
  );

/** Vẽ lại mỗi ms để đồng hồ trong trang luôn đúng. */
export function useNow(ms = 30e3) {
  const [, set] = useState(0);
  useEffect(() => {
    const t = setInterval(() => set((x) => x + 1), ms);
    return () => clearInterval(t);
  }, [ms]);
  return app.now();
}
