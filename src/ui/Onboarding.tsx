// Mở đầu: làm quen, chat, hướng dẫn, bộ câu hỏi, rồi vào trang. Làm lại (retake) chỉ đi qua phần động lực.
import { ArrowLeft, ArrowRight, Bell, Calendar, CalendarOff, CirclePause, CirclePlay, EyeOff, Fingerprint, Info as InfoIcon, MessageCircle, Moon, Pencil, Plus, Timer, Upload } from 'lucide-react';
import { type ReactNode, useEffect, useMemo, useRef, useState } from 'react';
import { longDate } from '../data/day';
import { makeHabit, type Profile } from '../data/models';
import {
  blockSites, energies, feels, formatAny, formats, habitPresets, labelOf, langs, lengths, levels, moments, motives, needFromFeels, nevers, type Opt, scrollBands, scrollMid, sources, sports, themes, tones,
} from '../data/options';
import { app, useApp } from '../data/store';
import { useAccount } from '../logic/account';
import { pickClips } from '../logic/clips';
import { askNotif, notifState } from '../logic/flow';
import { step1, step3 } from '../logic/voice';
import { AccountModal } from './Account';
import { importIcs, WeekTemplate } from './Calendar';
import { Chat } from './Chat';
import { Chip, Chips, Dizzy, type Face, go, HoldButton, Info, OptRow, Sea, toggleIn } from './common';
import { habitIcons } from './icons';
import { ClipCard } from './Reel';

const full = [
  'welcome', 'source', 'notice', 'chat', 'guide1', 'guide2', 'guide3', 'qMoment', 'qMotive', 'qTheme', 'qClip', 'qVibe', 'qTone', 'qIntensity', 'qHabits', 'qSchedule',
  'qScroll', 'math', 'year', 'qFeel', 'dontWorry', 'result', 'apps', 'notif', 'hold', 'start',
] as const;
type Step = (typeof full)[number];
const again: Step[] = ['qMoment', 'qMotive', 'qTheme', 'qClip', 'qVibe', 'qTone', 'qIntensity', 'qFeel', 'result'];

/** Mặt và lời của Dizzy ở nửa biển bên trái. */
const side: Record<Step, [Face, string]> = {
  welcome: ['wink', 'Chào bạn! Mình là Dizzy, cá đèn lồng sống dưới biển.'],
  source: ['happy', 'Cảm ơn nha.'],
  notice: ['notice', 'Mình có chuyện muốn nói với bạn.'],
  chat: ['notice', 'Chuyện riêng, nên mình nhắn tin cho bạn.'],
  guide1: ['reel', 'Việc thứ nhất: giúp bạn bắt đầu.'],
  guide2: ['calm', 'Việc thứ hai: giúp bạn kịp dừng lại.'],
  guide3: ['notice', 'Việc thứ ba: nhắc đúng lúc.'],
  qMoment: ['ask', 'Giờ mình hỏi vài câu để làm riêng cho bạn.'],
  qMotive: ['excited', 'Cái gì làm bạn muốn cố gắng?'],
  qTheme: ['reel', 'Mình có gần 200 clips lận.'],
  qClip: ['reel', 'Clip ngắn thôi, xem xong là vào học.'],
  qVibe: ['think', 'Mỗi người hợp một kiểu.'],
  qTone: ['wink', 'Bạn thích mình nói kiểu nào?'],
  qIntensity: ['notice', 'Mình hứa không làm phiền ban đêm.'],
  qHabits: ['cheer', 'Chọn ít thôi, dễ giữ hơn.'],
  qSchedule: ['ask', 'Biết lúc bạn bận thì mình im.'],
  qScroll: ['gentle', 'Không phán xét đâu nha.'],
  math: ['worried', 'Mình tính thử nhé.'],
  year: ['worried', 'Nhìn cả năm nè.'],
  qFeel: ['gentle', 'Thành thật với mình thôi.'],
  dontWorry: ['hug', 'Có mình ở đây rồi.'],
  result: ['proud', 'Hồ sơ của bạn đây!'],
  apps: ['ask', 'Trang nào hay kéo bạn đi?'],
  notif: ['notice', 'Mình nhắn như vầy nè.'],
  hold: ['excited', 'Sẵn sàng chưa?'],
  start: ['cheer', 'Đi thôi!'],
};

const DRAFT = 'disgret.draft';
interface Draft {
  i: number;
  p: Profile;
  habits: string[];
  custom: string[];
}
const fresh = (retake: boolean): Draft => {
  const p = structuredClone(app.profile);
  if (!retake) Object.assign(p, { motives: [], themes: [], formats: [], source: '' });
  return { i: 0, p, habits: ['Ôn bài 25 phút', 'Đọc sách 20 phút', 'Uống 8 ly nước'], custom: [] };
};
const loadDraft = (retake: boolean): Draft => {
  if (!retake)
    try {
      const d = JSON.parse(sessionStorage.getItem(DRAFT) ?? '');
      if (d?.p && full[d.i]) return d;
    } catch {
      /* chưa có bản nháp */
    }
  return fresh(retake);
};

export function Onboarding({ retake = false }: { retake?: boolean }) {
  useApp();
  const [d, setD] = useState(() => loadDraft(retake));
  const { p } = d;
  const steps: readonly Step[] = retake ? again : full;
  const step = steps[d.i];
  const name = p.name.trim() || 'bạn';
  const up = (o: Partial<Profile>) => setD((x) => ({ ...x, p: { ...x.p, ...o } }));
  // Tải lại trang giữa chừng vẫn ở đúng câu đang trả lời.
  useEffect(() => {
    if (!retake) sessionStorage.setItem(DRAFT, JSON.stringify(d));
  }, [d, retake]);
  useEffect(() => void scrollTo(0, 0), [d.i]);

  const finish = () => {
    const prof = { ...p, name: p.name.trim(), need: needFromFeels(p.feels), onboarded: true, tourPending: retake ? p.tourPending : true };
    // Làm lại chỉ đổi phần câu hỏi, giữ các cài đặt khác vừa đổi ở tab khác.
    app.profile = retake ? { ...app.profile, ...Object.fromEntries(retakeKeys.map((k) => [k, prof[k]])) } : prof;
    if (!retake) {
      const startKey = app.todayK;
      app.habits.push(
        ...habitPresets.filter((h) => d.habits.includes(h.name)).map((h) => makeHabit({ name: h.name, anchor: h.anchor, icon: h.icon, autoFocus: !!h.autoFocus, goal: h.goal ?? 1, unit: h.unit ?? '', startKey })),
        ...d.custom.map((n) => makeHabit({ name: n, startKey })),
      );
      app.moodPromptShownKey = app.todayK; // ngày đầu đã trả lời nhiều rồi, sáng mai mới hỏi tâm trạng
      sessionStorage.removeItem(DRAFT);
    }
    app.changed();
    go('/');
  };
  const next = () => (d.i === steps.length - 1 ? finish() : setD((x) => ({ ...x, i: x.i + 1 })));
  const back = () => (d.i ? setD((x) => ({ ...x, i: x.i - 1 })) : retake && go('/cai-dat/dong-luc'));

  const [face, say] = side[step];
  return (
    <div className="ob">
      <Sea scene="day">
        <div className="brandtxt" style={{ fontSize: 20, fontWeight: 800 }}>
          DisGret
        </div>
        <div className="say" style={{ color: 'var(--ink)' }}>
          {say}
        </div>
        <Dizzy face={face} size={innerWidth < 900 ? 120 : 210} bob />
      </Sea>
      <main>
        {(d.i > 0 || retake) && (
          <button className="ib" aria-label="Quay lại" title="Quay lại" style={{ marginLeft: -10, marginBottom: 10 }} onClick={back}>
            <ArrowLeft size={21} />
          </button>
        )}
        <div className="fade" key={step}>
          <Page step={step} d={d} setD={setD} p={p} up={up} next={next} name={name} retake={retake} />
        </div>
      </main>
    </div>
  );
}
const retakeKeys = ['moment', 'motives', 'themes', 'sports', 'formats', 'lang', 'maxLen', 'energy', 'never', 'tone', 'level', 'feels', 'need'] as const;

const Frame = ({ title, sub, children, onNext, disabled, label = 'Tiếp tục', hint }: { title?: string; sub?: string; children?: ReactNode; onNext?: () => void; disabled?: boolean; label?: string; hint?: ReactNode }) => (
  <form
    className="col g14"
    onSubmit={(e) => {
      e.preventDefault();
      if (!disabled) onNext?.();
    }}
  >
    {title && (
      <div style={{ marginBottom: 6 }}>
        <h1 className="ttl">{title}</h1>
        {sub && (
          <p className="mut" style={{ marginTop: 6 }}>
            {sub}
          </p>
        )}
      </div>
    )}
    {children}
    {onNext && (
      <div className="foot">
        <button className="btn b1 bL" disabled={disabled}>
          {label}
        </button>
        {hint && <span className="sm mut">{hint}</span>}
      </div>
    )}
  </form>
);

const fmt = (h: number) => `${h}`.replace('.', ',');

/** Người đã có tài khoản thì lấy dữ liệu về, khỏi làm lại bộ câu hỏi. */
function LoginLink() {
  const acc = useAccount();
  const [open, setOpen] = useState(false);
  if (acc.session)
    return (
      <p className="sm mut" style={{ marginTop: 18 }}>
        Đã đăng nhập {acc.session.email}.
      </p>
    );
  return (
    <>
      <button className="link" style={{ marginTop: 18 }} onClick={() => setOpen(true)}>
        Đã có tài khoản? Đăng nhập
      </button>
      {open && <AccountModal onClose={() => setOpen(false)} />}
    </>
  );
}

interface PageProps {
  step: Step;
  d: Draft;
  setD: React.Dispatch<React.SetStateAction<Draft>>;
  p: Profile;
  up: (o: Partial<Profile>) => void;
  next: () => void;
  name: string;
  retake: boolean;
}
function Page({ step, d, setD, p, up, next, name, retake }: PageProps) {
  const single = (title: string, sub: string, opts: Opt[], v: string, on: (id: string) => void) => (
    <Frame title={title} sub={sub} onNext={next} disabled={!v}>
      <div className="grid2">
        {opts.map((o) => (
          <OptRow key={o.id} on={v === o.id} title={o.label} sub={o.sub} onClick={() => on(o.id)} />
        ))}
      </div>
    </Frame>
  );
  const multi = (title: string, sub: string, opts: Opt[], key: 'motives' | 'themes' | 'feels', max?: number, extra?: ReactNode) => (
    <Frame title={title} sub={sub} onNext={next} disabled={!p[key].length} hint={max ? `Đã chọn ${p[key].length}/${max}` : `Đã chọn ${p[key].length}`}>
      <div className="grid2">
        {opts.map((o) => (
          <OptRow key={o.id} on={p[key].includes(o.id)} title={o.label} sub={o.sub} onClick={() => up({ [key]: toggleIn(p[key], o.id, max) })} />
        ))}
      </div>
      {extra}
    </Frame>
  );
  const guide = (title: string, body: string, art?: ReactNode) => (
    <Frame title={title} onNext={next}>
      <p style={{ fontSize: 16, maxWidth: 560 }}>{body}</p>
      {art}
    </Frame>
  );
  switch (step) {
    case 'welcome':
      return (
        <>
          <Frame title="Chào bạn, mình là Dizzy" sub="Mình giúp bạn bắt đầu học, và quay lại khi lỡ bị cuốn đi." onNext={next} disabled={!p.name.trim()} label={p.name.trim() ? `Bắt đầu với tên ${p.name.trim()}` : 'Nhập tên để bắt đầu'}>
            <label className="f" style={{ maxWidth: 420, marginTop: 12 }}>
              Mình gọi bạn là gì?
              <input className="inp" autoFocus maxLength={20} value={p.name} placeholder="Tên hoặc biệt danh" autoComplete="off" onChange={(e) => up({ name: e.target.value })} />
            </label>
            <p className="sm mut">Không cần tài khoản. Tên chỉ lưu trên máy này, trừ khi bạn đăng nhập.</p>
          </Frame>
          <LoginLink />
        </>
      );
    case 'source':
      return single('Bạn biết DisGret từ đâu?', 'Để nhóm biết nên kể về DisGret ở đâu.', sources, p.source, (source) => up({ source }));
    case 'notice':
      return (
        <div className="col g20" style={{ maxWidth: 560 }}>
          <h1 className="ttl">{name}, tới lúc tụi mình nói chuyện về những gì đang xảy ra rồi!</h1>
          <button className="card flex g12" style={{ padding: 14, textAlign: 'left', cursor: 'pointer' }} onClick={next}>
            <Dizzy face="notice" size={46} />
            <span className="grow">
              <span className="flex between">
                <b>Dizzy</b>
                <span className="sm mut">bây giờ</span>
              </span>
              {name} ơi, mình cần nói chuyện chút.
            </span>
          </button>
          <button className="btn b1 bL" style={{ alignSelf: 'flex-start' }} onClick={next}>
            <MessageCircle size={18} /> Nhắn với Dizzy
          </button>
        </div>
      );
    case 'chat':
      return <Chat name={name} onDone={next} />;
    case 'guide1':
      return guide(
        'Giữ 3 giây, xem 3 clips, rồi vào học',
        'Nút Vào học ở góc trên bên trái. Giữ đủ 3 giây (thả tay là huỷ). Dizzy chiếu 3 clips hợp với bạn, bạn bỏ qua để vào học luôn cũng được, rồi chọn thời gian học. Lời nhắc động lực có thể kèm 1 clip. Ngoài ra không có trang lướt clip.',
      );
    case 'guide2':
      return guide(
        'Rời tab giữa giờ học? Dừng 10 giây đã',
        'Trong phiên Focus, lỡ mở YouTube hay TikTok rồi quay lại sẽ gặp khoảng dừng 10 giây trên nền biển. Hết 10 giây, bạn tự chọn học tiếp, xem 1 clip lấy động lực, hay rời đi có giờ giấc.',
        <Sea calm style={{ height: 190, borderRadius: 20, display: 'grid', placeItems: 'center', maxWidth: 560 }}>
          <span className="num" style={{ width: 92, height: 92, borderRadius: 99, display: 'grid', placeItems: 'center', background: 'var(--scard)', color: 'var(--ink)', border: '3px solid var(--ink)', fontSize: 34, fontWeight: 800 }}>
            10
          </span>
        </Sea>,
      );
    case 'guide3':
      return guide(
        'Dizzy nhắc vào lúc bạn rảnh',
        'Thêm việc không cần ghi giờ. Dizzy xem thời khoá biểu, tìm khoảng trống rồi nhắc: “Hôm nay bạn còn 2 việc chưa làm”. Lúc bận, lúc Focus và từ 22:00 tới 07:00 Dizzy im lặng.',
        <div className="card pad g8" style={{ maxWidth: 420 }}>
          <p className="sm mut">{longDate(app.today)}</p>
          {[
            ['7:30', 'Toán rời rạc', '#4C86C6', 'rgba(76,134,198,.18)'],
            ['9:45', 'Lập trình', '#4C86C6', 'rgba(76,134,198,.18)'],
            ['15:10', 'Dizzy: Còn 2 việc chưa làm', 'var(--green)', 'var(--greenT)'],
            ['17:00', 'Dạy kèm Toán', 'var(--amber)', 'var(--amberT)'],
          ].map(([t, l, c, bg]) => (
            <div key={t} className="flex g10" style={{ background: bg, borderLeft: `3px solid ${c}`, borderRadius: 8, padding: '8px 10px' }}>
              <span className="num sm mut" style={{ width: 38 }}>
                {t}
              </span>
              <b>{l}</b>
            </div>
          ))}
        </div>,
      );
    case 'qMoment':
      return single('Bạn hay vướng nhất ở lúc nào?', 'Chọn 1. Dizzy sẽ ưu tiên giúp bạn ở lúc đó.', moments, p.moment, (moment) => up({ moment }));
    case 'qMotive':
      return multi('Điều gì làm bạn muốn cố gắng?', 'Chọn tối đa 3. Clip động lực sẽ xoay quanh những điều này.', motives, 'motives', 3);
    case 'qTheme':
      return multi(
        'Bạn thích xem clip về chủ đề gì?',
        'Chọn tối đa 3. Dizzy lấy clip từ đây trước, thỉnh thoảng thử chủ đề khác.',
        themes,
        'themes',
        3,
        p.themes.includes('sport') && (
          <div className="col g8">
            <p className="lbl">Thể thao nào?</p>
            <Chips opts={sports} value={p.sports} onPick={(id) => up({ sports: toggleIn(p.sports, id) })} />
          </div>
        ),
      );
    case 'qClip':
      return (
        <Frame title="Kiểu clip nào làm bạn muốn học?" sub="Chọn bao nhiêu cũng được." onNext={next}>
          <div className="grid2">
            {formats.map((o) => (
              <OptRow key={o.id} on={p.formats.includes(o.id)} title={o.label} sub={o.sub} onClick={() => up({ formats: toggleIn(p.formats, o.id) })} />
            ))}
            <OptRow on={!p.formats.length} title={formatAny.label} sub={formatAny.sub} onClick={() => up({ formats: [] })} />
          </div>
          <p className="lbl">Ngôn ngữ</p>
          <Chips opts={langs} value={p.lang} onPick={(lang) => up({ lang })} />
          <p className="sm mut">Đa số clip là tiếng Anh có chữ ngắn. Chọn “Chỉ tiếng Việt” thì ít clip hơn, dễ lặp lại hơn.</p>
          <p className="lbl">Độ dài</p>
          <Chips opts={lengths} value={`${p.maxLen}`} onPick={(v) => up({ maxLen: +v })} />
        </Frame>
      );
    case 'qVibe':
      return (
        <Frame title="Lúc cần động lực, bạn muốn clip thế nào?" sub="Chọn 1." onNext={next}>
          <div className="grid2">
            {energies.map((o) => (
              <OptRow key={o.id} on={p.energy === o.id} title={o.label} sub={o.sub} onClick={() => up({ energy: o.id })} />
            ))}
          </div>
          <p className="lbl">Không muốn thấy</p>
          <Chips opts={nevers} value={p.never} onPick={(id) => up({ never: toggleIn(p.never, id) })} />
          <p className="sm mut">Clip có nhãn này sẽ không bao giờ hiện. Đổi được trong Cài đặt.</p>
        </Frame>
      );
    case 'qTone':
      return single('Dizzy nên nói với bạn kiểu nào?', 'Dùng cho lời nhắc, khoảng dừng 10 giây và lời chào clip.', tones, p.tone, (tone) => up({ tone }));
    case 'qIntensity':
      return (
        <Frame title="Dizzy nhắc bạn dày cỡ nào?" sub="Đổi lúc nào cũng được trong Cài đặt." onNext={next}>
          <div className="grid2">
            {levels.map((o) => (
              <OptRow key={o.id} on={p.level === o.id} title={o.label} sub={o.sub} onClick={() => up({ level: o.id })} />
            ))}
          </div>
          <div className="card pad g10">
            <p className="lbl">Mỗi ngày</p>
            {[
              ['1', 'Nhắc nhẹ', 'Đến giờ rảnh, còn việc chưa làm'],
              ['2', 'Nhắc động lực', 'Câu bạn tự viết hoặc 1 clip'],
              ['3', 'Hỏi bạn', '“Dời hay làm bản nhỏ?”'],
              ['■', 'Dừng', 'Hôm nay không nhắc nữa'],
            ].map(([n, a, b]) => (
              <div key={n} className="flex g10">
                <span className="it" style={{ width: 28, height: 28, borderRadius: 99, fontWeight: 700 }}>
                  {n}
                </span>
                <b>{a}</b>
                <span className="sm mut">{b}</span>
              </div>
            ))}
          </div>
          <Info icon={Moon}>Từ 22:00 đến 07:00 Dizzy luôn im lặng.</Info>
        </Frame>
      );
    case 'qHabits':
      return <HabitStep d={d} setD={setD} next={next} />;
    case 'qSchedule':
      return <ScheduleStep next={next} />;
    case 'qScroll':
      return single('Mỗi ngày bạn đang lướt khoảng bao lâu?', 'Không cần chính xác. Đoán gần đúng là được.', scrollBands, `${p.scrollBand}`, (v) => up({ scrollBand: +v }));
    case 'math': {
      const h = scrollMid[p.scrollBand];
      const year = Math.round((h * 365) / 24);
      const big = (n: string, unit: string, red = false) => (
        <div style={{ textAlign: 'center' }}>
          <div className={`num${red ? ' red' : ''}`} style={{ fontSize: 60, fontWeight: 800, letterSpacing: '-.04em', lineHeight: 1 }}>
            {n}
          </div>
          <span className="mut">{unit}</span>
        </div>
      );
      return (
        <Frame title={`Tính nhanh nhé, ${name}`} onNext={next}>
          <div className="flex wrap" style={{ gap: 26, margin: '24px 0' }}>
            {big(fmt(h), 'giờ mỗi ngày')}
            <ArrowRight color="var(--ink2)" />
            {big(`${Math.round(h * 30)}`, 'giờ mỗi tháng')}
            <ArrowRight color="var(--ink2)" />
            {big(`${year}`, 'ngày mỗi năm', true)}
          </div>
          <p style={{ fontSize: 18, fontWeight: 700 }}>…trôi vào việc lướt</p>
          <p className="sm mut">
            Lấy giữa khoảng bạn chọn ({scrollBands[p.scrollBand].label.toLowerCase()}): {fmt(h)} giờ × 365 ngày ÷ 24 ≈ {year} ngày.
          </p>
        </Frame>
      );
    }
    case 'year': {
      const free = 122;
      const lost = Math.min(Math.round((scrollMid[p.scrollBand] * 365) / 24), free);
      return (
        <Frame title="Đây là một năm của bạn" sub={`Mỗi chấm là 1 ngày. Trừ ngủ, học, ăn uống và việc vặt, còn khoảng ${free} ngày rảnh.`} onNext={next}>
          <div className="flex wrap" style={{ gap: 5, maxWidth: 620 }} role="img" aria-label={`${lost} trên ${free} ngày rảnh đang dành cho việc lướt`}>
            {Array.from({ length: 365 }, (_, i) => (
              <span key={i} style={{ width: 12, height: 12, borderRadius: 99, background: i < 365 - free ? 'var(--miss)' : i < 365 - free + lost ? 'var(--red)' : 'var(--green)' }} />
            ))}
          </div>
          <div className="flex wrap g14 sm mut">
            {[
              ['var(--miss)', 'Ngủ, học, việc khác'],
              ['var(--green)', 'Thời gian rảnh'],
              ['var(--red)', 'Lướt'],
            ].map(([c, l]) => (
              <span key={l} className="flex g6">
                <span style={{ width: 10, height: 10, borderRadius: 99, background: c }} />
                {l}
              </span>
            ))}
          </div>
          <p style={{ fontSize: 18, fontWeight: 700 }}>
            {lost} trên {free} ngày rảnh đang dành cho việc lướt.
          </p>
        </Frame>
      );
    }
    case 'qFeel':
      return multi('Lướt xong, bạn có thấy như vậy không?', 'Chọn những gì đúng với bạn.', feels, 'feels');
    case 'dontWorry':
      return guide(`Đừng lo, ${name}. Chuyện đó sắp thay đổi!`, 'Với DisGret, bạn không cần ý chí sắt đá. Chỉ cần bắt đầu, và quay lại khi lỡ trượt.');
    case 'result':
      return <Result p={p} next={next} retake={retake} />;
    case 'apps':
      return (
        <Frame
          title="Trang nào hay kéo bạn đi?"
          sub="Bấm để chọn. Dizzy không đọc nội dung bạn xem."
          onNext={next}
          label={p.blocked.length ? `Dừng ${p.pauseSeconds} giây với ${p.blocked.length} trang trong giờ Focus` : 'Không chọn trang nào'}
        >
          <div className="grid2">
            {blockSites.map((b) => (
              <OptRow key={b.id} on={p.blocked.includes(b.id)} title={b.name} sub={b.host} onClick={() => up({ blocked: toggleIn(p.blocked, b.id) })} />
            ))}
          </div>
          <div className="card pad g12">
            <div className="flex g12">
              <span className="it" style={{ background: 'var(--amberT)', color: 'var(--amber)' }}>
                <Timer size={18} />
              </span>
              <div>
                <b>Trong giờ Focus</b>
                <div className="sm mut">Rời tab rồi quay lại sẽ gặp khoảng dừng {p.pauseSeconds} giây. Trang web không tự chặn được trang khác.</div>
              </div>
            </div>
            <div className="flex g12">
              <span className="it" style={{ background: 'var(--greenT)', color: 'var(--green)' }}>
                <CirclePlay size={18} />
              </span>
              <div>
                <b>Ngoài giờ Focus</b>
                <div className="sm mut">Không dừng gì cả. Bạn dùng thoải mái</div>
              </div>
            </div>
          </div>
        </Frame>
      );
    case 'notif':
      return (
        <div className="col g14">
          <div>
            <h1 className="ttl">Dizzy sẽ nhắc bạn như thế này</h1>
            <p className="mut" style={{ marginTop: 6 }}>
              Theo giọng {labelOf(tones, p.tone)}, mức {labelOf(levels, p.level)} bạn vừa chọn.
            </p>
          </div>
          {[
            ['15:40', step1(p.tone, 2, ['Ôn bài 25 phút', 'Nộp bài tập Toán'], '17:00')],
            ['16:40', step3(p.tone, 'Ôn bài', '19:30')],
          ].map(([t, b]) => (
            <div key={t} className="card flex g10" style={{ padding: 14, maxWidth: 520, alignItems: 'flex-start' }}>
              <Dizzy face="happy" size={38} />
              <div className="grow">
                <div className="flex between">
                  <b>Dizzy</b>
                  <span className="sm mut">{t}</span>
                </div>
                {b}
              </div>
            </div>
          ))}
          <Info icon={Moon}>22:00 đến 07:00: im lặng, không ngoại lệ</Info>
          <Info icon={CalendarOff}>Không nhắc khi bạn đang có lịch bận hoặc đang Focus</Info>
          <Info icon={EyeOff}>Lời nhắc không bao giờ nhắc tên trang hay nội dung bạn xem</Info>
          <Info icon={InfoIcon}>Chỉ nhắc được khi DisGret còn mở ở một tab, tab nền cũng được.{!app.events.length && ' Chưa có thời khoá biểu: Dizzy coi 07:00–22:00 là giờ trống.'}</Info>
          <div className="foot" style={{ display: 'flex', gap: 12 }}>
            {notifState() !== 'none' && (
              <button
                className="btn b1 bL"
                onClick={async () => {
                  up({ notifAllowed: await askNotif() });
                  next();
                }}
              >
                <Bell size={18} /> Cho phép thông báo
              </button>
            )}
            <button className="btn b2 bL" onClick={next}>
              Để sau
            </button>
          </div>
        </div>
      );
    case 'hold':
      return (
        <div className="col g20" style={{ alignItems: 'center', textAlign: 'center', paddingTop: '8vh' }}>
          <h1 className="ttl">Sẵn sàng sống phiên bản tốt nhất của mình chưa, {name}?</h1>
          <p className="mut">Giữ chuột trên nút để xác nhận, hoặc chọn nút rồi giữ phím cách</p>
          <HoldButton onDone={next} ms={1800} icon={Fingerprint} label="Giữ" />
        </div>
      );
    case 'start':
      return (
        <Frame title={`Xong rồi, ${name}`} sub="Thay lướt vô thức bằng thói quen tốt, cùng Dizzy" onNext={next} label="Bắt đầu hành trình">
          {(
            [
              [CirclePlay, 'Clip động lực đúng kiểu bạn: 3 clips trước giờ học, 1 clip trong lời nhắc'],
              [CirclePause, 'Dừng 10 giây khi bạn rời tab trong giờ Focus'],
              [Calendar, 'Thói quen, lịch và lời nhắc vào giờ rảnh'],
            ] as const
          ).map(([I, s]) => (
            <div key={s} className="flex g12">
              <span className="it">
                <I size={18} />
              </span>
              {s}
            </div>
          ))}
        </Frame>
      );
  }
}

function HabitStep({ d, setD, next }: Pick<PageProps, 'd' | 'setD' | 'next'>) {
  const [v, setV] = useState('');
  const add = () => {
    const t = v.trim();
    if (t && !d.custom.includes(t)) setD((x) => ({ ...x, custom: [...x.custom, t] }));
    setV('');
  };
  return (
    <Frame title="Tháng này bạn muốn giữ thói quen nào?" sub="Mỗi ngày tick đã làm hoặc chưa, có thói quen thì bấm từng lần. Giữa tháng vẫn thêm được." onNext={next} hint={`Đã chọn ${d.habits.length + d.custom.length}`}>
      {['Học tập', 'Thể chất', 'Tinh thần'].map((g) => (
        <div key={g} className="col g8">
          <p className="lbl">{g}</p>
          <div className="grid2">
            {habitPresets
              .filter((h) => h.group === g)
              .map((h) => {
                const I = habitIcons[h.icon];
                return <OptRow key={h.name} on={d.habits.includes(h.name)} title={h.name} sub={h.anchor} right={<I size={18} color="var(--ink2)" />} onClick={() => setD((x) => ({ ...x, habits: toggleIn(x.habits, h.name) }))} />;
              })}
          </div>
        </div>
      ))}
      <p className="lbl">Tự thêm</p>
      <div className="flex wrap g8">
        {d.custom.map((c) => (
          <Chip key={c} on label={`Bỏ ${c}`} onClick={() => setD((x) => ({ ...x, custom: x.custom.filter((y) => y !== c) }))}>
            {c} ✕
          </Chip>
        ))}
      </div>
      <div className="flex g8" style={{ maxWidth: 460 }}>
        <input
          className="inp"
          maxLength={40}
          value={v}
          placeholder="Ví dụ: Học từ vựng 15 phút"
          aria-label="Thói quen mới"
          onChange={(e) => setV(e.target.value)}
          onKeyDown={(e) => {
            if (e.key !== 'Enter') return;
            e.preventDefault();
            add();
          }}
        />
        <button type="button" className="btn b2" disabled={!v.trim()} onClick={add}>
          <Plus size={16} /> Thêm
        </button>
      </div>
    </Frame>
  );
}

function ScheduleStep({ next }: { next: () => void }) {
  const [tpl, setTpl] = useState(false);
  const row = (Icon: typeof Upload, title: string, sub: string, on: () => void) => (
    <button type="button" className="opt" onClick={on}>
      <span className="it">
        <Icon size={18} />
      </span>
      <span className="grow">
        <b>{title}</b>
        <span className="sm mut">{sub}</span>
      </span>
    </button>
  );
  return (
    <>
      <Frame title="Bạn có thời khoá biểu không?" sub="Dizzy chỉ nhắc vào giờ trống, nên cần biết lúc nào bạn bận." onNext={next} label={app.events.length ? 'Tiếp tục' : 'Để sau'} hint={app.events.length ? `Đã có ${app.events.length} lịch` : 'Thêm sau trong mục Lịch cũng được'}>
        <div className="grid2">
          {row(Upload, 'Nhập file lịch (.ics)', 'Xuất từ Google Calendar hoặc cổng thông tin trường', importIcs)}
          {row(Pencil, 'Tự nhập tuần mẫu', 'Vài phút, lặp lại mỗi tuần', () => setTpl(true))}
        </div>
      </Frame>
      {tpl && <WeekTemplate onClose={() => setTpl(false)} />}
    </>
  );
}

function Result({ p, next, retake }: Pick<PageProps, 'p' | 'next' | 'retake'>) {
  const need = needFromFeels(p.feels);
  // Chọn thử trên bản sao để clip mẫu không bị tính là đã xem.
  const first = useRef(structuredClone(app.clips)).current;
  const sample = useMemo(() => pickClips(first, 1, { ...p, need }, { mood: app.moodToday, ctx: 'notif' })[0], []); // eslint-disable-line
  const names = (o: Opt[], ids: string[]) => ids.map((i) => labelOf(o, i)).join(', ') || 'Gì cũng được';
  const rows = [
    ['Vướng lúc', labelOf(moments, p.moment)],
    ['Động lực', names(motives, p.motives)],
    ['Chủ đề', names(themes, p.themes) + (p.themes.includes('sport') && p.sports.length ? ` · ${names(sports, p.sports)}` : '')],
    ['Kiểu clip', names(formats, p.formats)],
    ['Năng lượng', labelOf(energies, p.energy)],
    ['Không xem', p.never.length ? names(nevers, p.never) : 'Không có'],
    ['Giọng, mức nhắc', `${labelOf(tones, p.tone)} · ${labelOf(levels, p.level)}`],
    ['Sau khi lướt cần', need === 'comfort' ? 'Được vỗ về trước' : 'Được thúc một chút'],
    ['Ngôn ngữ, độ dài', `${labelOf(langs, p.lang)} · ${labelOf(lengths, `${p.maxLen}`)}`],
  ];
  return (
    <Frame title="Bộ động lực của bạn" sub="Mỗi clip trong thư viện có nhãn giống vậy. Dizzy chọn clip trùng nhãn nhất, xáo trộn để mỗi lần một clip mới. Đổi được trong Cài đặt." onNext={next} label={retake ? 'Lưu hồ sơ' : 'Tiếp tục'}>
      <div className="card pad g10">
        {rows.map(([k, v]) => (
          <div key={k} className="flex g12" style={{ alignItems: 'flex-start' }}>
            <span className="sm mut" style={{ width: 120, flex: 'none' }}>
              {k}
            </span>
            <b>{v}</b>
          </div>
        ))}
      </div>
      {sample && (
        <>
          <p className="lbl">Thử một clip mẫu</p>
          <ClipCard clip={sample} />
        </>
      )}
    </Frame>
  );
}
