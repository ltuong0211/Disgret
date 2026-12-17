// Tài khoản: đăng nhập, tạo tài khoản, trạng thái đồng bộ, đăng xuất, xoá tài khoản.
import { Cloud, CloudOff, Eye, EyeOff, LogOut, RefreshCw, Trash2, UserRound } from 'lucide-react';
import { type FormEvent, type ReactNode, useState } from 'react';
import { hhmm, minOf } from '../data/day';
import { app } from '../data/store';
import { account, type Ask, errorText, useAccount } from '../logic/account';
import { isCopy } from '../logic/cells';
import { focus } from '../logic/focus';
import { Confirm, go, Info, Modal, toast } from './common';

type Mode = 'in' | 'up' | 'forgot';

/** Dòng trạng thái ngắn, dùng ở Tài khoản và thanh bên. */
export function syncText() {
  if (account.status === 'syncing') return 'Đang đồng bộ…';
  if (account.status === 'offline') return 'Chưa có mạng. Có mạng lại sẽ tự gửi.';
  if (account.status === 'error') return 'Chưa đồng bộ được, sẽ tự thử lại.';
  return account.lastAt ? `Đã đồng bộ lúc ${hhmm(minOf(account.lastAt))}` : 'Chưa đồng bộ';
}

function Password({ label, value, onChange, fresh }: { label: string; value: string; onChange: (v: string) => void; fresh?: boolean }) {
  const [show, setShow] = useState(false);
  return (
    <label className="f">
      {label}
      <span style={{ position: 'relative', display: 'block', marginTop: 6 }}>
        <input className="inp" style={{ fontWeight: 500, paddingRight: 46 }} type={show ? 'text' : 'password'} required value={value} autoComplete={fresh ? 'new-password' : 'current-password'} onChange={(e) => onChange(e.target.value)} />
        <button type="button" className="ib" style={{ position: 'absolute', right: 2, top: 2, width: 40, height: 40 }} aria-label={show ? 'Ẩn mật khẩu' : 'Hiện mật khẩu'} onClick={() => setShow(!show)}>
          {show ? <EyeOff size={17} /> : <Eye size={17} />}
        </button>
      </span>
    </label>
  );
}
/** Bấm một lần là chờ, lỗi thì hiện câu báo ngay dưới ô nhập. */
function useSubmit() {
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState('');
  const run = async (f: () => Promise<unknown>) => {
    if (busy) return;
    setBusy(true);
    setError('');
    try {
      await f();
    } catch (e) {
      setError(errorText(e));
    }
    setBusy(false);
  };
  return { busy, error, setError, run };
}
const Wrong = ({ children }: { children: ReactNode }) => (
  <p className="sm" role="alert" style={{ color: 'var(--red)', fontWeight: 700 }}>
    {children}
  </p>
);

/** Form đăng nhập, tạo tài khoản, quên mật khẩu. onDone: đã vào xong. */
export function AccountForm({ start = 'in', onDone }: { start?: Mode; onDone?: () => void }) {
  const [mode, setMode] = useState<Mode>(start);
  const [email, setEmail] = useState('');
  const [pw, setPw] = useState('');
  const [ask, setAsk] = useState<Ask | null>(null);
  const [sent, setSent] = useState(false);
  const { busy, error, setError, run } = useSubmit();
  const turn = (m: Mode) => (setMode(m), setError(''), setSent(false));

  const done = () => {
    toast(app.profile.onboarded ? `Đã đăng nhập ${account.session?.email}.` : 'Đã đăng nhập. Tài khoản này chưa có dữ liệu, mình bắt đầu nhé.');
    onDone?.();
  };
  const submit = (e: FormEvent) => {
    e.preventDefault();
    e.stopPropagation();
    if (mode === 'up' && pw.length < 8) return setError('Mật khẩu cần ít nhất 8 ký tự.');
    void run(async () => {
      if (mode === 'forgot') {
        await account.reset(email);
        return setSent(true);
      }
      const a = await (mode === 'up' ? account.signUp(email, pw) : account.signIn(email, pw));
      a ? setAsk(a) : done();
    });
  };

  return (
    <>
      <form className="col g14" onSubmit={submit} style={{ maxWidth: 440 }}>
        <label className="f">
          Email
          <input className="inp" type="email" required value={email} autoComplete="email" onChange={(e) => setEmail(e.target.value)} />
        </label>
        {mode !== 'forgot' && <Password key={mode} label={mode === 'up' ? 'Mật khẩu, ít nhất 8 ký tự' : 'Mật khẩu'} value={pw} onChange={setPw} fresh={mode === 'up'} />}
        {mode === 'up' && (
          <div className="sm col g8" style={{ background: 'var(--bg)', borderRadius: 14, padding: 14 }}>
            <p>
              <b>Lưu lên tài khoản:</b> tên, hồ sơ động lực, thói quen, việc, lịch, lịch sử Focus, ngọc trai và đồ đã đổi. Dữ liệu nằm trên máy chủ Firebase của Google ở Singapore do nhóm DisGret quản lý, người dùng khác không đọc được.
            </p>
            <p>
              <b>Ở lại trên máy:</b> tâm trạng và những gì bạn viết về nó, danh sách trang hay kéo bạn đi.
            </p>
            <p>Bạn xoá tài khoản lúc nào cũng được, ngay tại mục này. Nếu bạn dưới 16 tuổi, hãy hỏi ý kiến bố mẹ trước khi tạo tài khoản.</p>
          </div>
        )}
        {error && <Wrong>{error}</Wrong>}
        {sent && (
          <p className="sm" role="status">
            Nếu {email.trim()} có tài khoản, thư đặt lại mật khẩu sẽ tới trong vài phút. Nhớ xem cả mục thư rác.
          </p>
        )}
        <div className="flex wrap g14">
          <button className="btn b1" disabled={busy}>
            {busy ? 'Đợi chút…' : mode === 'up' ? 'Đồng ý và tạo tài khoản' : mode === 'forgot' ? 'Gửi thư đặt lại' : 'Đăng nhập'}
          </button>
          {mode === 'in' && (
            <button type="button" className="link" onClick={() => turn('forgot')}>
              Quên mật khẩu?
            </button>
          )}
        </div>
        <p className="sm mut">
          {mode === 'in' ? 'Chưa có tài khoản? ' : mode === 'up' ? 'Đã có tài khoản? ' : 'Nhớ ra rồi? '}
          <button type="button" className="link" onClick={() => turn(mode === 'in' ? 'up' : 'in')}>
            {mode === 'in' ? 'Tạo tài khoản' : 'Đăng nhập'}
          </button>
        </p>
      </form>
      {ask && (
        <AskModal
          ask={ask}
          onDone={() => (setAsk(null), done())}
          onClose={() => {
            setAsk(null);
            toast('Chưa đăng nhập. Dữ liệu trên máy vẫn nguyên.');
          }}
        />
      )}
    </>
  );
}

/** Hai bên đều có dữ liệu: người dùng chọn gộp hay thay. */
function AskModal({ ask, onDone, onClose }: { ask: Ask; onDone: () => void; onClose: () => void }) {
  const { busy, error, run } = useSubmit();
  const pick = (how: 'merge' | 'replace') => run(() => account.choose(ask, how).then(onDone));
  const merge = (
    <button key="merge" className={`btn wide ${ask.foreign ? 'b2' : 'b1'}`} disabled={busy} onClick={() => pick('merge')}>
      Gộp cả hai
    </button>
  );
  const replace = (
    <button key="replace" className={`btn wide ${ask.foreign ? 'b1' : 'b2'}`} disabled={busy} onClick={() => pick('replace')}>
      Chỉ dùng dữ liệu của tài khoản
    </button>
  );
  const count = [app.habits.filter((h) => !h.archived).length, app.tasks.length, app.events.length];
  return (
    <Modal title={ask.foreign ? 'Dữ liệu trên máy là của tài khoản khác' : 'Cả hai nơi đều có dữ liệu'} onClose={() => !busy && onClose()} width={440}>
      <p>
        Máy này đang có {count[0]} thói quen, {count[1]} việc và {count[2]} mục lịch.{ask.foreign ? ' Chúng thuộc về tài khoản đăng nhập lần trước.' : ' Tài khoản của bạn cũng đã có dữ liệu.'}
      </p>
      <p className="sm mut">
        Gộp thì giữ hết, {isCopy(app.journal.cells, ask.remote) ? 'mục trùng chỉ giữ một bản, ngọc trai không tính hai lần' : 'ngọc trai cộng lại'}, tên và cài đặt lấy theo tài khoản. Chỉ dùng dữ liệu của tài khoản thì mọi thứ đang có trên máy này bị xoá, kể cả tâm trạng.
      </p>
      {error && <Wrong>{error}</Wrong>}
      <div className="col g8">
        {ask.foreign ? [replace, merge] : [merge, replace]}
        <button className="btn b2 wide" disabled={busy} onClick={onClose}>
          Thôi, chưa đăng nhập
        </button>
      </div>
    </Modal>
  );
}

export function AccountModal({ onClose }: { onClose: () => void }) {
  return (
    <Modal title="Đăng nhập" onClose={onClose} width={460}>
      <AccountForm onDone={onClose} />
    </Modal>
  );
}

export function AccountTab() {
  const a = useAccount();
  const [dlg, setDlg] = useState<'' | 'out' | 'del'>('');
  if (!a.session)
    return (
      <>
        {a.notice && <Info icon={CloudOff}>{a.notice}</Info>}
        <section className="card pad g14">
          <div>
            <b>Dùng chung dữ liệu trên máy tính và điện thoại</b>
            <p className="sm mut">Đăng nhập cùng một tài khoản ở cả hai nơi. Không đăng nhập thì DisGret vẫn dùng được như thường, dữ liệu chỉ ở trên máy này.</p>
          </div>
          <AccountForm />
        </section>
      </>
    );
  const busy = a.status === 'syncing';
  return (
    <>
      <section className="card" style={{ overflow: 'hidden' }}>
        <div className="row">
          <span className="it">
            <UserRound size={18} />
          </span>
          <div className="grow" style={{ minWidth: 0 }}>
            <b style={{ overflowWrap: 'anywhere' }}>{a.session.email}</b>
            <div className="sm mut" role="status">
              {syncText()}
            </div>
          </div>
          <button className="btn b2 sml" disabled={busy} onClick={() => void a.sync()}>
            <RefreshCw size={15} /> Đồng bộ ngay
          </button>
        </div>
        <div className="row" style={{ borderTop: '1px solid var(--line)' }}>
          <span className="it">
            <LogOut size={18} />
          </span>
          <div className="grow">
            <b>Đăng xuất</b>
            <div className="sm mut">Dữ liệu trên tài khoản vẫn còn</div>
          </div>
          <button className="btn b2 sml" onClick={() => (focus.active ? toast('Kết thúc phiên Focus rồi hãy đăng xuất nhé.') : setDlg('out'))}>
            Đăng xuất
          </button>
        </div>
        <div className="row" style={{ borderTop: '1px solid var(--line)' }}>
          <span className="it">
            <Trash2 size={18} />
          </span>
          <div className="grow">
            <b>Xoá tài khoản</b>
            <div className="sm mut">Xoá tài khoản và mọi dữ liệu đã lưu trên mạng</div>
          </div>
          <button className="btn b2 sml" onClick={() => setDlg('del')}>
            Xoá
          </button>
        </div>
      </section>
      <Info icon={Cloud}>Sửa ở máy này thì vài giây sau có trên tài khoản, máy kia nhận khi bạn mở lên. Mất mạng vẫn dùng bình thường. Tâm trạng và danh sách trang hay kéo bạn đi chỉ ở trên từng máy.</Info>
      {dlg === 'out' && <SignOut onClose={() => setDlg('')} />}
      {dlg === 'del' && <Remove onClose={() => setDlg('')} />}
    </>
  );
}

function SignOut({ onClose }: { onClose: () => void }) {
  const [sure, setSure] = useState(false);
  const dirty = app.journal.dirty;
  const out = async (wipe: boolean) => {
    onClose();
    await account.signOut(wipe);
    toast(wipe ? 'Đã đăng xuất và xoá dữ liệu khỏi máy này.' : 'Đã đăng xuất. Dữ liệu vẫn ở trên máy này.');
    if (wipe) go('/');
  };
  if (sure)
    return (
      <Confirm
        danger
        title="Xoá dữ liệu khỏi máy này?"
        text={`Tâm trạng chỉ có trên máy này nên sẽ mất hẳn.${dirty ? ' Một số thay đổi gần đây chưa kịp gửi lên tài khoản cũng sẽ mất.' : ''} Những thứ khác vẫn còn trên tài khoản.`}
        yes="Đăng xuất và xoá"
        no="Thôi"
        onYes={() => void out(true)}
        onClose={onClose}
      />
    );
  return (
    <Modal title="Đăng xuất" onClose={onClose} width={420}>
      <p>Máy riêng của bạn thì cứ giữ dữ liệu lại. Máy dùng chung thì nên xoá để người sau không xem được.</p>
      <div className="col g8">
        <button className="btn b1 wide" onClick={() => void out(false)}>
          Giữ dữ liệu trên máy này
        </button>
        <button className="btn b2 wide" onClick={() => setSure(true)}>
          Xoá khỏi máy này
        </button>
      </div>
    </Modal>
  );
}

function Remove({ onClose }: { onClose: () => void }) {
  const [pw, setPw] = useState('');
  const { busy, error, run } = useSubmit();
  return (
    <Modal title="Xoá tài khoản?" onClose={() => !busy && onClose()} width={420}>
      <form
        className="col g14"
        onSubmit={(e) => {
          e.preventDefault();
          void run(async () => {
            await account.remove(pw);
            onClose();
            toast('Đã xoá tài khoản. Dữ liệu trên máy này vẫn còn.');
          });
        }}
      >
        <p>Tài khoản {account.session?.email} và mọi dữ liệu đã lưu trên mạng sẽ bị xoá, không khôi phục được. Dữ liệu đang có trên máy này vẫn giữ nguyên.</p>
        <Password label="Nhập mật khẩu để xác nhận" value={pw} onChange={setPw} />
        {error && <Wrong>{error}</Wrong>}
        <div className="flex g8">
          <button className="btn b1" style={{ background: 'var(--red)', color: '#fff' }} disabled={busy}>
            {busy ? 'Đang xoá…' : 'Xoá tài khoản'}
          </button>
          <button type="button" className="btn b2" disabled={busy} onClick={onClose}>
            Thôi
          </button>
        </div>
      </form>
    </Modal>
  );
}
