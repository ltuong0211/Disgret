// Hỏi tâm trạng hôm qua mỗi sáng. Câu trả lời chỉnh cách nhắc và chọn clip hôm nay.
import { Check, House, Lock, Sparkles } from 'lucide-react';
import { useState } from 'react';
import { greeting, keyOf, parseKey, shortDate } from '../data/day';
import { labelOf, levelGap, levelMax, levels, moodLabels, moodReasons } from '../data/options';
import { app, useApp } from '../data/store';
import { moodFollowUp, moodQuestion } from '../logic/voice';
import { Chips, Dizzy, go, Info, moodFaces, toggleIn } from './common';

export function MoodPage({ dayKey }: { dayKey?: string }) {
  useApp();
  const yesterday = app.yesterdayK;
  // Chỉ ghi cho ngày đã qua; địa chỉ lạ thì về hôm qua.
  const k = dayKey && /^\d{4}-\d\d-\d\d$/.test(dayKey) && keyOf(parseKey(dayKey)) === dayKey && dayKey <= yesterday ? dayKey : yesterday;
  const old = app.moods[k];
  const [score, setScore] = useState(dayKey ? (old?.score ?? 0) : 0);
  const [reasons, setReasons] = useState<string[]>(old?.reasons ?? []);
  const [text, setText] = useState(old?.text ?? '');
  const [saved, setSaved] = useState(!dayKey && !!old);
  const isYesterday = k === yesterday;

  const save = (skip = false) => {
    const known = moodReasons(score);
    app.setMood(k, { score, reasons: skip ? [] : reasons.filter((r) => known.includes(r)), text: skip ? '' : text.trim() });
    if (isYesterday) setSaved(true);
    else go('/thoi-quen');
  };
  if (saved && app.moods[k]) return <Adapt onAgain={() => (setSaved(false), setScore(0))} />;

  return (
    <div className="page" style={{ maxWidth: 820 }}>
      <div className="head">
        <div>
          <p className="lbl">{isYesterday ? `${greeting(app.now())}${app.profile.name && `, ${app.profile.name}`}` : 'Sửa tâm trạng'}</p>
          <h1 className="ttl">{score ? moodFollowUp(score) : isYesterday ? 'Ngày hôm qua của bạn như thế nào?' : `${shortDate(parseKey(k))} của bạn thế nào?`}</h1>
        </div>
      </div>
      <div className="card pad flex wrap" style={{ gap: 28, alignItems: 'flex-start' }}>
        <div key={score} className="dz-pop" style={{ margin: 'auto' }}>
          <Dizzy face={score ? moodFaces[score - 1] : 'ask'} size={150} bob />
        </div>
        <div className="col g14" style={{ flex: '1 1 340px' }}>
          {!score ? (
            <>
              <p className="mut">{shortDate(parseKey(k))}. Chọn một mặt.</p>
              <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fill,minmax(84px,1fr))', gap: 10 }}>
                {moodLabels.map((l, i) => (
                  <button key={l} className="opt" style={{ flexDirection: 'column', textAlign: 'center', padding: 12 }} onClick={() => setScore(i + 1)}>
                    <Dizzy face={moodFaces[i]} size={62} />
                    <b>{l}</b>
                  </button>
                ))}
              </div>
              <Info icon={Lock}>Dizzy dùng câu trả lời để chỉnh cách nhắc và chọn clip hôm nay. Chỉ lưu trên máy này.</Info>
            </>
          ) : (
            <>
              <div className="flex wrap between g8">
                <b>
                  {moodLabels[score - 1]} · {shortDate(parseKey(k))}
                </b>
                <button className="link" onClick={() => setScore(0)}>
                  Chọn lại mặt
                </button>
              </div>
              <p className="mut">{moodQuestion(score)}</p>
              <Chips opts={moodReasons(score).map((r) => ({ id: r, label: r }))} value={reasons} onPick={(r) => setReasons(toggleIn(reasons, r))} />
              <label>
                <textarea className="inp" maxLength={200} value={text} placeholder="Bạn tự viết" aria-label="Bạn tự viết" onChange={(e) => setText(e.target.value)} />
                <span className="sm mut num" style={{ float: 'right' }}>
                  {text.length}/200
                </span>
              </label>
              <Info icon={score <= 2 ? Lock : Sparkles}>
                {score <= 2
                  ? 'Chỉ bạn xem được. Dizzy không gửi đi đâu.'
                  : score === 3
                    ? 'Hôm nay Dizzy giữ cách nhắc như bạn đã chọn.'
                    : 'Hôm nay Dizzy giữ nhịp như bạn chọn và ưu tiên clip tiếp lửa.'}
              </Info>
              <div className="flex wrap g14">
                <button className="btn b1 bL" onClick={() => save()}>
                  Lưu
                </button>
                {score <= 2 && (
                  <button className="link" onClick={() => save(true)}>
                    Không muốn kể lúc này
                  </button>
                )}
              </div>
            </>
          )}
        </div>
      </div>
    </div>
  );
}

function Adapt({ onAgain }: { onAgain: () => void }) {
  const s = app.moodToday ?? 3;
  const low = s <= 2;
  const lv = app.levelToday;
  const pace = `cách ${levelGap[lv]} phút, tối đa ${levelMax[lv]} lần`;
  const rows = low
    ? [
        ['Nhắc thưa hơn', `Mức ${labelOf(levels, lv)} hôm nay: ${pace}${lv === app.profile.level ? '' : ` (bạn chọn ${labelOf(levels, app.profile.level)})`}`],
        ['Giọng Nhẹ nhàng cả ngày', 'Không nhắc dồn, không đùa về việc trễ'],
        ['Clip trước Focus nhẹ nhàng hơn', 'Ưu tiên clip an ủi, bỏ clip quá mạnh'],
        ['Gợi ý bản nhỏ', 'Việc khó có lựa chọn làm 10 phút'],
      ]
    : s === 3
      ? [
          ['Nhắc như bạn đã chọn', `Mức ${labelOf(levels, lv)}: ${pace}`],
          ['Clip theo sở thích của bạn', 'Đổi mới mỗi lần, hạn chế lặp lại'],
        ]
      : [
          ['Clip tiếp lửa', 'Ưu tiên clip mạnh, đẩy bạn vào việc'],
          ['Giữ nhịp như bạn chọn', `Mức ${labelOf(levels, lv)}: ${pace}`],
        ];
  return (
    <div className="page" style={{ maxWidth: 820 }}>
      <div className="head">
        <div>
          <p className="lbl">{low ? 'Hôm nay mình đi chậm lại cùng bạn nha' : 'Dizzy chỉnh hôm nay theo bạn'}</p>
          <h1 className="ttl">Cảm ơn bạn đã kể với mình</h1>
        </div>
      </div>
      <div className="card pad flex wrap" style={{ gap: 28 }}>
        <Dizzy face={low ? 'hug' : 'cheer'} size={150} wear={app.wear} bob style={{ margin: 'auto' }} />
        <div className="col g14" style={{ flex: '1 1 340px' }}>
          {rows.map(([a, b]) => (
            <div key={a} className="flex g12">
              <span className="ck on">
                <Check size={16} strokeWidth={3} />
              </span>
              <div>
                <b>{a}</b>
                <div className="sm mut">{b}</div>
              </div>
            </div>
          ))}
          {app.lowStreak3 && (
            <p style={{ background: 'var(--amberT)', padding: 14, borderRadius: 14 }}>
              Mấy hôm nay có vẻ nặng nề. Nếu bạn thấy quá sức, hãy nói với người bạn tin, thầy cô, hoặc gọi Tổng đài 111 (miễn phí, 24/7) để được lắng nghe.
            </p>
          )}
          <div className="flex wrap g14">
            <a className="btn b1 bL" href="#/">
              <House size={18} /> Về Trang chủ
            </a>
            <button className="link" onClick={onAgain}>
              Làm lại
            </button>
          </div>
          <p className="sm mut">Mai mình hỏi lại từ 07:00. Muốn đổi cách nhắc thì vào Cài đặt, mục Nhắc nhở.</p>
        </div>
      </div>
    </div>
  );
}
