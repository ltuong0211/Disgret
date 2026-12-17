// Cài đặt: tài khoản (không bắt buộc), nhắc nhở, động lực; xuất, nhập, xoá tại mục Dữ liệu.
import { ChevronRight, Clock, Cloud, Download, Eye, Lock, type LucideIcon, MessageCircle, Moon, Palette, RotateCcw, Sparkles, TriangleAlert, Trash2, Upload, UserRound, Bell, Timer, Heart } from 'lucide-react';
import { type ReactNode, useState } from 'react';
import { hhmm } from '../data/day';
import { blockSites, energies, formats, labelOf, langs, lengths, levels, moments, motives, needs, nevers, type Opt, sounds, sports, themes, tones } from '../data/options';
import { app, scenes, useApp } from '../data/store';
import { useAccount } from '../logic/account';
import { askNotif, notifState, notify, setFlow } from '../logic/flow';
import { planDay } from '../logic/reminders';
import { toneSample } from '../logic/voice';
import { AccountTab, syncText } from './Account';
import { WeekTemplate } from './Calendar';
import { Chip, Chips, Confirm, Dizzy, go, Info, Modal, OptRow, toast, Toggle, toggleIn } from './common';

const tabs = [
  ['', 'Tổng quan', Overview],
  ['tai-khoan', 'Tài khoản', AccountTab],
  ['nhac-nho', 'Nhắc nhở', Reminders],
  ['dong-luc', 'Hồ sơ động lực', Motivation],
  ['khoang-dung', 'Khoảng dừng', Pausing],
  ['du-lieu', 'Dữ liệu', Data],
] as const;
const set = (o: Partial<typeof app.profile>) => {
  Object.assign(app.profile, o);
  app.changed();
};

export function Settings({ tab }: { tab: string }) {
  useApp();
  const [, title, Body] = tabs.find((t) => t[0] === tab) ?? tabs[0];
  return (
    <div className="page" style={{ maxWidth: 1080 }}>
      <div className="head">
        <div>
          <p className="lbl">Cài đặt</p>
          <h1 className="ttl">{title}</h1>
        </div>
      </div>
      <div className="setgrid">
        <nav className="setnav" aria-label="Mục cài đặt">
          {tabs.map(([id, l]) => (
            <a key={id} className={`nv${l === title ? ' on' : ''}`} href={`#/cai-dat${id && `/${id}`}`}>
              {l}
            </a>
          ))}
        </nav>
        <div className="stack">
          <Body />
        </div>
      </div>
    </div>
  );
}

const Row = ({ icon: Icon, title, sub, onClick, right }: { icon: LucideIcon; title: string; sub?: string; onClick?: () => void; right?: ReactNode }) => {
  const body = (
    <>
      <span className="it">
        <Icon size={18} />
      </span>
      <span className="grow">
        <b style={{ display: 'block' }}>{title}</b>
        {sub && <span className="sm mut">{sub}</span>}
      </span>
      {right ?? (onClick && <ChevronRight size={18} color="var(--ink2)" />)}
    </>
  );
  return onClick ? (
    <button className="row" style={{ width: '100%', background: 'none', border: 0, borderTop: '1px solid var(--line)', textAlign: 'left', cursor: 'pointer', fontSize: 14 }} onClick={onClick}>
      {body}
    </button>
  ) : (
    <div className="row" style={{ borderTop: '1px solid var(--line)' }}>
      {body}
    </div>
  );
};
const Section = ({ title, children }: { title: string; children: ReactNode }) => (
  <section className="card pad g12">
    <p className="lbl">{title}</p>
    {children}
  </section>
);

function TextModal({ title, hint, value, max, onSave, onClose }: { title: string; hint: string; value: string; max: number; onSave: (v: string) => void; onClose: () => void }) {
  const [v, setV] = useState(value);
  return (
    <Modal title={title} onClose={onClose} width={420}>
      <form
        className="col g14"
        onSubmit={(e) => {
          e.preventDefault();
          onSave(v.trim());
          onClose();
        }}
      >
        <input className="inp" autoFocus maxLength={max} value={v} placeholder={hint} aria-label={title} onChange={(e) => setV(e.target.value)} />
        <div className="flex g8">
          <button className="btn b1">Lưu</button>
          <button type="button" className="btn b2" onClick={onClose}>
            Huỷ
          </button>
        </div>
      </form>
    </Modal>
  );
}

function Overview() {
  const p = app.profile;
  const acc = useAccount();
  const [dlg, setDlg] = useState('');
  const weekly = app.events.reduce((a, e) => a + e.days.length, 0);
  return (
    <>
      <section className="card" style={{ overflow: 'hidden' }}>
        <div className="row">
          <span className="it" style={{ background: 'var(--pri)', color: 'var(--onpri)', borderRadius: 99, width: 44, height: 44, fontWeight: 800, fontSize: 18 }}>
            {(p.name[0] ?? 'D').toUpperCase()}
          </span>
          <div className="grow">
            <b>{p.name || 'Bạn'}</b>
            <div className="sm mut">{acc.session ? 'Dùng chung dữ liệu trên các máy' : 'Dùng trên máy này'}</div>
          </div>
          <button className="btn b2 sml" onClick={() => setDlg('name')}>
            Đổi tên
          </button>
        </div>
        <Row icon={Cloud} title="Tài khoản" sub={acc.session ? `${acc.session.email} · ${syncText()}` : 'Đăng nhập để dùng chung dữ liệu với điện thoại'} onClick={() => go('/cai-dat/tai-khoan')} />
        <Row icon={MessageCircle} title="Giọng của Dizzy" sub={labelOf(tones, p.tone)} onClick={() => go('/cai-dat/nhac-nho')} />
        <Row icon={Bell} title="Mức nhắc" sub={labelOf(levels, p.level)} onClick={() => go('/cai-dat/nhac-nho')} />
        <Row icon={Moon} title="Giờ im lặng" sub="22:00 – 07:00, cố định" right={<Lock size={16} />} />
        <Row icon={Sparkles} title="Động lực và clip" sub={`${p.motives.length} động lực · ${p.themes.length} chủ đề · ${p.formats.length ? `${p.formats.length} kiểu clip` : 'mọi kiểu clip'}`} onClick={() => go('/cai-dat/dong-luc')} />
        <Row icon={Timer} title={`Dừng ${p.pauseSeconds} giây`} sub={`${p.blocked.length} trang hay kéo bạn đi`} onClick={() => go('/cai-dat/khoang-dung')} />
        <Row icon={Clock} title="Thời khoá biểu" sub={weekly ? `Tuần mẫu · ${weekly} buổi` : 'Chưa có'} onClick={() => setDlg('week')} />
        <Row icon={UserRound} title="Xem lại hướng dẫn" sub="3 bước ở Trang chủ" onClick={() => (set({ tourPending: true }), go('/'))} />
        <Row icon={Lock} title="Quyền riêng tư" sub={acc.session ? 'Dữ liệu ở trên máy và trên tài khoản của bạn' : 'Dữ liệu ở trên máy'} onClick={() => setDlg('privacy')} />
      </section>
      <Section title="Giao diện">
        <div className="flex wrap g12">
          <Palette size={18} />
          <Chips
            opts={[
              { id: 'light', label: 'Sáng' },
              { id: 'dark', label: 'Tối' },
              { id: 'system', label: 'Theo máy' },
            ]}
            value={p.themeMode}
            onPick={(themeMode) => set({ themeMode })}
          />
        </div>
      </Section>
      <Section title="Phiên Focus mặc định">
        <p>
          {p.focusMinutes} phút · {p.rounds} vòng · {labelOf(sounds, p.sound)}
        </p>
        <button
          className="btn b2 sml"
          style={{ alignSelf: 'flex-start' }}
          onClick={() => {
            setFlow({ setup: {} });
            go('/vao-hoc');
          }}
        >
          Mở màn chọn thời gian
        </button>
      </Section>
      <p className="sm mut">DisGret bản web</p>
      {dlg === 'name' && <TextModal title="Dizzy gọi bạn là gì?" hint="Tên hoặc biệt danh" value={p.name} max={20} onSave={(name) => set({ name })} onClose={() => setDlg('')} />}
      {dlg === 'week' && <WeekTemplate onClose={() => setDlg('')} />}
      {dlg === 'privacy' && (
        <Modal title="Quyền riêng tư" onClose={() => setDlg('')}>
          <p>Không đăng nhập thì thói quen, việc, tâm trạng, lịch đều lưu trong trình duyệt trên máy này, không gửi lên mạng.</p>
          <p>Đăng nhập thì tên, hồ sơ động lực, thói quen, việc, lịch, lịch sử Focus, ngọc trai và đồ đã đổi có thêm một bản trên Firebase của Google ở Singapore, để các máy của bạn dùng chung. Tâm trạng thì không gửi đi đâu, dù có đăng nhập hay không.</p>
          <p>Clip động lực nằm trên kho Firebase của Google, nên cần mạng để xem. Kho chỉ thấy máy bạn tải clip nào, không biết bạn là ai trong DisGret.</p>
          <p>Trong giờ Focus, trang chỉ biết bạn rời tab lúc nào và bao lâu. Dizzy không biết bạn mở trang gì hay xem gì.</p>
          <p>Xoá dữ liệu duyệt web là mất những gì chỉ có trên máy. Muốn giữ lại, dùng Xuất dữ liệu.</p>
          <button className="btn b1" onClick={() => setDlg('')}>
            Đã hiểu
          </button>
        </Modal>
      )}
    </>
  );
}

function Reminders() {
  const p = app.profile;
  const blocked = notifState() === 'denied';
  const on = p.notifAllowed && notifState() === 'granted';
  // Xem thử cả ngày: tính từ 06:59, coi như chưa gửi lời nhắc nào.
  const plans = planDay(app, { nowMin: 419, sent: { key: app.todayK, count: 0, step: 0, lastAt: -9999, ids: [] } });
  return (
    <div className="two">
      <div>
        <section className="card pad g10" style={on ? undefined : { background: 'var(--amberT)' }}>
          <div className="flex wrap between g10">
            <div style={{ flex: '1 1 220px' }}>
              <b>{on ? 'Thông báo đang bật' : notifState() === 'none' ? 'Trình duyệt này không có thông báo' : 'Thông báo đang tắt'}</b>
              <div className="sm mut">
                {blocked
                  ? 'Trình duyệt đang chặn. Bấm biểu tượng cạnh địa chỉ trang, cho phép Thông báo rồi tải lại.'
                  : 'Dizzy nhắc được khi DisGret còn mở, kể cả ở tab nền. Đóng hẳn trang thì không nhắc được.'}
              </div>
            </div>
            {on ? (
              <div className="flex g8">
                <button className="btn b2 sml" onClick={() => !notify(toneSample(app.toneToday)) && toast('Trình duyệt không gửi được thông báo.')}>
                  Gửi thử
                </button>
                <button className="btn b2 sml" onClick={() => set({ notifAllowed: false })}>
                  Tắt
                </button>
              </div>
            ) : (
              !blocked &&
              notifState() !== 'none' && (
                <button className="btn b1 sml" onClick={async () => set({ notifAllowed: await askNotif() })}>
                  Bật thông báo
                </button>
              )
            )}
          </div>
        </section>
        <Section title="Giọng của Dizzy">
          {tones.map((o) => (
            <OptRow key={o.id} on={p.tone === o.id} title={o.label} sub={o.sub} onClick={() => set({ tone: o.id })} />
          ))}
        </Section>
        <Section title="Mức nhắc">
          <Chips opts={levels} value={p.level} onPick={(level) => set({ level })} />
          <p className="sm mut">{levels.find((l) => l.id === p.level)?.sub} · mỗi ngày tối đa 3 bước rồi dừng</p>
          <div className="lines">
            <div className="flex g14" style={{ padding: '12px 0' }}>
              <div className="grow">
                <b>Giờ im lặng 22:00 – 07:00</b>
                <div className="sm mut">Cố định, không tắt được</div>
              </div>
              <Lock size={18} />
            </div>
            <Toggle on={p.freeSlotReminders} onChange={(freeSlotReminders) => set({ freeSlotReminders })} title="Nhắc vào giờ trống trong lịch" sub="Không nhắc khi đang bận hoặc đang Focus" />
            <Toggle on={p.prepReminder} onChange={(prepReminder) => set({ prepReminder })} title="Nhắc chuẩn bị trước lịch" sub="15 phút trước buổi có bật nhắc" />
            <Toggle on={p.moodAsk} onChange={(moodAsk) => set({ moodAsk })} title="Hỏi tâm trạng hôm qua lúc 07:00" sub="Lời nhắc đầu tiên sau giờ im lặng" />
            <Toggle on={p.daySummary} onChange={(daySummary) => set({ daySummary })} title="Tổng kết cuối ngày lúc 21:00" sub="Giấc ngủ, chọn việc cho mai" />
          </div>
          {(app.moodToday ?? 3) <= 2 && <Info icon={Heart}>Hôm nay Dizzy đang nhắc nhẹ hơn vì bạn chấm ngày hôm qua chưa vui. Mai tự về như bạn chọn.</Info>}
        </Section>
      </div>
      <Section title="Xem thử cả ngày hôm nay">
        <p className="sm mut">
          Giọng {labelOf(tones, app.toneToday)} · mức {labelOf(levels, app.levelToday)}
        </p>
        {!plans.length && <p className="mut">Hôm nay không có lời nhắc nào.</p>}
        {plans.map((x, i) => (
          <div key={i} className="flex g10" style={{ alignItems: 'flex-start', background: 'var(--bg)', borderRadius: 14, padding: 12 }}>
            <Dizzy face="notice" size={32} />
            <div className="grow">
              <div className="flex between">
                <b>Dizzy</b>
                <span className="sm mut num">{hhmm(x.at)}</span>
              </div>
              <p className="sm">{x.body}</p>
            </div>
          </div>
        ))}
        <p className="sm mut">Dựa trên lịch và việc hiện có. Xong việc thì các bước sau tự huỷ.</p>
      </Section>
    </div>
  );
}

function Motivation() {
  const p = app.profile;
  const [dlg, setDlg] = useState('');
  const one = (title: string, opts: Opt[], v: string, on: (id: string) => void) => (
    <div className="col g8">
      <b>{title}</b>
      <Chips opts={opts} value={v} onPick={on} />
    </div>
  );
  const many = (title: string, opts: Opt[], key: 'motives' | 'themes' | 'sports' | 'formats' | 'never', max?: number) => (
    <div className="col g8">
      <b>{title}</b>
      <Chips opts={opts} value={p[key]} onPick={(id) => set({ [key]: toggleIn(p[key], id, max) })} />
    </div>
  );
  return (
    <>
      <p className="mut">Trước mỗi phiên Focus, Dizzy so nhãn của clip với các lựa chọn dưới đây để gợi ý cho bạn. Bấm để bật, tắt.</p>
      <section className="card pad g20">
        {one('Vướng lúc', moments, p.moment, (moment) => set({ moment }))}
        {many('Động lực · tối đa 3', motives, 'motives', 3)}
        {many('Chủ đề · tối đa 3', themes, 'themes', 3)}
        {p.themes.includes('sport') && many('Thể thao nào', sports, 'sports')}
        {many('Kiểu clip · bỏ trống là gì cũng được', formats, 'formats')}
        {one('Năng lượng', energies, p.energy, (energy) => set({ energy }))}
        {one('Sau khi lướt cần', needs, p.need, (need) => set({ need }))}
        {one('Ngôn ngữ', langs, p.lang, (lang) => set({ lang }))}
        {one('Độ dài', lengths, `${p.maxLen}`, (v) => set({ maxLen: +v }))}
        {many('Không muốn thấy', nevers, 'never')}
      </section>
      <section className="card" style={{ overflow: 'hidden' }}>
        <Row icon={Heart} title="Clip bạn đã thả tim" sub={`${app.clips.liked.length} clip · nhãn của chúng được ưu tiên hơn`} />
        <Row icon={MessageCircle} title="Câu bạn tự viết" sub={p.pledge ? `“${p.pledge}”` : 'Dizzy nhắc lại câu này lúc bạn nản'} onClick={() => setDlg('pledge')} />
        <Row icon={Sparkles} title="Phần thưởng tự hứa" sub={p.reward || 'Ví dụ: Xong 6 việc thì tối xem 1 tập phim'} onClick={() => setDlg('reward')} />
        <Row icon={RotateCcw} title="Làm lại bộ câu hỏi" sub="Chỉ hỏi lại phần động lực, dữ liệu khác giữ nguyên" onClick={() => go('/lam-lai')} />
      </section>
      <p className="sm mut">Mỗi lần xem là clip mới. Dizzy tránh lặp lại 40 clip gần nhất và clip đã xem trong 3 ngày.</p>
      {dlg === 'pledge' && <TextModal title="Câu bạn tự viết" hint="Ví dụ: Làm vì mẹ, vì mình." value={p.pledge} max={80} onSave={(pledge) => set({ pledge })} onClose={() => setDlg('')} />}
      {dlg === 'reward' && <TextModal title="Phần thưởng tự hứa" hint="Ví dụ: Xong 6 việc thì tối xem 1 tập phim" value={p.reward} max={80} onSave={(reward) => set({ reward })} onClose={() => setDlg('')} />}
    </>
  );
}

function Pausing() {
  const p = app.profile;
  return (
    <>
      <section className="card pad flex g12" style={{ background: 'var(--amberT)', alignItems: 'flex-start' }}>
        <TriangleAlert size={19} color="var(--amber)" />
        <p>
          Trang web không chặn được trang khác. DisGret nhận ra lúc bạn rời tab trong phiên Focus, rồi hiện khoảng dừng khi bạn quay lại. Muốn chặn ngay lúc gõ địa chỉ TikTok hay YouTube thì cần thêm tiện ích mở rộng cho trình duyệt, bản này chưa có.
        </p>
      </section>
      <Section title="Trang hay kéo bạn đi">
        <p className="sm mut">Các trang này hiện ở màn đang học. Mở từ đó sẽ gặp khoảng dừng trước rồi mới mở.</p>
        <div className="lines">
          {blockSites.map((b) => (
            <Toggle key={b.id} on={p.blocked.includes(b.id)} onChange={() => set({ blocked: toggleIn(p.blocked, b.id) })} title={b.name} sub={b.host} />
          ))}
        </div>
      </Section>
      <section className="card pad g20">
        <div className="col g8">
          <b>Thời gian dừng</b>
          <div className="flex g8">
            {[10, 20].map((s) => (
              <Chip key={s} on={p.pauseSeconds === s} onClick={() => set({ pauseSeconds: s })}>
                {s} giây
              </Chip>
            ))}
          </div>
        </div>
        <div className="col g8">
          <b>Nền</b>
          <div className="flex wrap g8">
            {scenes.map((it) => {
              const own = app.owned.includes(it.id);
              return (
                <Chip key={it.id} on={p.pauseScene === it.id} onClick={() => (own ? set({ pauseScene: it.id }) : toast(`Đổi ${it.name} trong Cửa hàng Gret trước nhé.`))}>
                  {!own && <Lock size={13} />}
                  {it.name}
                </Chip>
              );
            })}
          </div>
        </div>
        <div className="col g8">
          <b>Sau {p.pauseSeconds} giây, cho rời đi tối đa</b>
          <div className="flex wrap g8">
            {[5, 10, -1].map((m) => (
              <Chip key={m} on={p.allowMinutes === m} onClick={() => set({ allowMinutes: m })}>
                {m < 0 ? 'Tới hết phiên' : `${m} phút`}
              </Chip>
            ))}
          </div>
        </div>
        <button className="btn b2" style={{ alignSelf: 'flex-start' }} onClick={() => setFlow({ overlay: { type: 'pause', preview: true } })}>
          <Eye size={17} /> Xem trước khoảng dừng
        </button>
      </section>
      <Info icon={Lock}>Ngoài giờ Focus không dừng gì cả. Dizzy chỉ biết bạn rời tab bao lâu.</Info>
    </>
  );
}

function Data() {
  const signedIn = !!useAccount().session;
  const [ask, setAsk] = useState<'wipe' | { name: string; json: Record<string, unknown> } | null>(null);
  const download = () => {
    const a = document.createElement('a');
    a.href = URL.createObjectURL(new Blob([JSON.stringify(app.toJson(), null, 1)], { type: 'application/json' }));
    a.download = `disgret-${app.todayK}.json`;
    a.click();
    setTimeout(() => URL.revokeObjectURL(a.href), 1000);
  };
  const pick = () => {
    const inp = document.createElement('input');
    inp.type = 'file';
    inp.accept = '.json,application/json';
    inp.onchange = async () => {
      const f = inp.files?.[0];
      if (!f) return;
      try {
        const json = JSON.parse(await f.text());
        if (!json?.profile) throw 0;
        setAsk({ name: f.name, json });
      } catch {
        toast('File này không phải dữ liệu DisGret.');
      }
    };
    inp.click();
  };
  const load = (json: Record<string, unknown>) => {
    const before = JSON.parse(JSON.stringify(app.toJson()));
    const use = (j: Record<string, unknown>) => {
      app.fromJson(j);
      app.profile.onboarded = true;
      app.changed();
    };
    try {
      use(json);
      toast('Đã nhập dữ liệu.', () => use(before));
    } catch {
      use(before);
      toast('File này không đọc được, dữ liệu cũ vẫn giữ nguyên.');
    }
  };
  return (
    <>
      <p className="mut">{signedIn ? 'Dữ liệu lưu trong trình duyệt này và trên tài khoản của bạn. Riêng tâm trạng chỉ có ở đây, đổi máy thì xuất ra file rồi nhập lại.' : 'Mọi thứ lưu trong trình duyệt này. Đổi máy hoặc đổi trình duyệt thì đăng nhập tài khoản, hoặc xuất ra file rồi nhập lại.'}</p>
      <section className="card" style={{ overflow: 'hidden' }}>
        <Row icon={Download} title="Xuất dữ liệu" sub="Tải về một file .json" onClick={download} />
        <Row icon={Upload} title="Nhập dữ liệu" sub="Nhận file xuất từ web hoặc từ app trên điện thoại" onClick={pick} />
        <Row icon={Trash2} title="Xoá toàn bộ dữ liệu" sub="Không khôi phục được" onClick={() => setAsk('wipe')} />
      </section>
      {ask === 'wipe' && (
        <Confirm
          danger
          title="Xoá toàn bộ dữ liệu?"
          text={`Mọi thói quen, việc, tâm trạng, lịch, ngọc trai và đồ đã đổi sẽ mất, không khôi phục được. ${signedIn ? 'Bạn đang đăng nhập nên dữ liệu trên tài khoản và trên các máy khác cũng bị xoá. Chỉ muốn xoá ở máy này thì đăng xuất rồi chọn xoá khỏi máy này.' : 'Bạn sẽ bắt đầu lại từ màn chào.'}`}
          yes="Xoá hết"
          no="Thôi"
          onYes={() => {
            app.wipe();
            go('/');
          }}
          onClose={() => setAsk(null)}
        />
      )}
      {ask && ask !== 'wipe' && <Confirm title="Thay dữ liệu hiện tại?" text={`Dữ liệu trong ${ask.name} sẽ thay toàn bộ dữ liệu đang có trên trang này${signedIn ? ' và trên tài khoản của bạn' : ''}.`} yes="Nhập" no="Thôi" onYes={() => load(ask.json)} onClose={() => setAsk(null)} />}
    </>
  );
}
