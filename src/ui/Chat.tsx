// Mở đầu: chat ngắn với Dizzy (3 lượt). Dizzy gõ từng dòng, người dùng chọn câu trả lời.
import { useEffect, useRef, useState } from 'react';
import { blockSites } from '../data/options';
import { Dizzy } from './common';

interface Part {
  lines: string[];
  replies: string[];
  apps?: boolean;
  research?: boolean;
}
const script = (name: string): Part[] => [
  { lines: [`hey ${name}`, 'nghe quen không nè?', 'lướt, thấy áy náy, tự nhủ “dừng thôi”', 'rồi lướt tiếp.'], replies: ['quen lắm 💀', 'đúng là mình luôn'] },
  {
    apps: true,
    lines: ['không phải lỗi của bạn đâu', 'mấy app đó có hàng nghìn kỹ sư chỉ để giữ bạn ở lại', 'trận này đâu có cân sức'],
    replies: ['thì ra là vậy', 'nghe nhẹ lòng hơn chút'],
  },
  { research: true, lines: ['nhưng có cách lấy lại thế trận!', 'mình hỏi bạn vài câu để chọn clip động lực hợp riêng với bạn nha'], replies: ['ok, hỏi đi'] },
];
const research = [
  ['Lên kế hoạch kiểu “nếu… thì…” giúp làm điều mình định làm nhiều hơn rõ rệt', 'Gollwitzer và Sheeran, 2006, tổng hợp 94 nghiên cứu'],
  ['Thói quen mới cần lặp lại khoảng 66 ngày để thành tự động, mỗi người nhanh chậm khác nhau', 'Lally và cộng sự, 2010'],
  ['Tạm dừng vài giây trước khi mở app giúp bớt mở app theo phản xạ', 'nguyên lý của khoảng dừng 10 giây'],
];

type Msg = { kind: 'dizzy' | 'me' | 'apps' | 'research'; text: string };

export function Chat({ name, onDone }: { name: string; onDone: () => void }) {
  const parts = useRef(script(name)).current;
  const [msgs, setMsgs] = useState<Msg[]>([]);
  const [part, setPart] = useState(0);
  const [queue, setQueue] = useState<Msg[]>([]);
  const bottom = useRef<HTMLDivElement>(null);

  useEffect(() => {
    const p = parts[part];
    const q: Msg[] = p.lines.map((text) => ({ kind: 'dizzy', text }));
    if (p.apps) q.unshift({ kind: 'apps', text: '' });
    if (p.research) q.splice(1, 0, { kind: 'research', text: '' });
    setQueue(q);
  }, [part, parts]);
  useEffect(() => {
    if (!queue.length) return;
    const reduce = matchMedia('(prefers-reduced-motion: reduce)').matches;
    const t = setTimeout(
      () => {
        setMsgs((m) => [...m, queue[0]]);
        setQueue((q) => q.slice(1));
      },
      reduce ? 60 : 380 + queue[0].text.length * 12,
    );
    return () => clearTimeout(t);
  }, [queue]);
  useEffect(() => void bottom.current?.scrollIntoView({ block: 'end', behavior: 'smooth' }), [msgs]);

  const ready = !queue.length && msgs.length > 0 && msgs[msgs.length - 1].kind !== 'me';
  const reply = (text: string) => {
    setMsgs((m) => [...m, { kind: 'me', text }]);
    if (part === parts.length - 1) setTimeout(onDone, 300);
    else setPart(part + 1);
  };
  const skip = () => {
    setMsgs((m) => [...m, ...queue]);
    setQueue([]);
  };

  return (
    <div className="col g8" style={{ maxWidth: 620 }}>
      <div className="flex g10" style={{ marginBottom: 8 }}>
        <Dizzy face="happy" size={44} />
        <div>
          <b>Dizzy</b>
          <div className="sm grn">{queue.length ? 'đang gõ…' : 'đang trò chuyện'}</div>
        </div>
      </div>
      <div className="col g8" aria-live="polite">
        {msgs.map((m, i) =>
          m.kind === 'apps' ? (
            <div key={i} className="bub bd flex wrap g6 fade">
              {blockSites.slice(0, 5).map((b) => (
                <span key={b.id} className="chip">
                  {b.name}
                </span>
              ))}
            </div>
          ) : m.kind === 'research' ? (
            <div key={i} className="bub bd col g12 fade" style={{ maxWidth: 480 }}>
              <p className="lbl grn">Có nghiên cứu</p>
              {research.map(([a, b]) => (
                <div key={a}>
                  <b>{a}</b>
                  <div className="sm mut">{b}</div>
                </div>
              ))}
            </div>
          ) : (
            <div key={i} className={`bub fade ${m.kind === 'me' ? 'bu' : 'bd'}`} style={/không phải lỗi/.test(m.text) ? { fontWeight: 800 } : undefined}>
              {m.text}
            </div>
          ),
        )}
        {queue.length > 0 && (
          <div className="bub bd fade" aria-hidden>
            <span className="dots">
              <i />
              <i />
              <i />
            </span>
          </div>
        )}
      </div>
      <div className="flex wrap g8 replies" style={{ justifyContent: 'flex-end', minHeight: 60, paddingTop: 8 }}>
        {ready ? (
          parts[part].replies.map((r, k) => (
            <button key={r} className="btn b1" style={{ ['--d' as string]: `${k * 60}ms` }} onClick={() => reply(r)}>
              {r}
            </button>
          ))
        ) : (
          <button className="link mut" onClick={skip}>
            Hiện nhanh
          </button>
        )}
      </div>
      <div ref={bottom} />
    </div>
  );
}
