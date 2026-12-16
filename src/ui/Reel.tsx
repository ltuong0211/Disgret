// Xem clip động lực. Trước Focus: 3 clips. Lời nhắc và khoảng dừng: 1 clip.
// Dizzy học từ việc xem hết, thả tim, vào học sau khi xem, hay lướt qua (rời trong chưa đầy 3 giây).
import { ArrowRight, Heart, Pause, Play, Volume2, VolumeX, X } from 'lucide-react';
import { useEffect, useRef, useState } from 'react';
import { useApp } from '../data/store';
import { type Clip, clipMeta, clipUrl, clipWhy, feedback } from '../logic/clips';
import type { ReelOverlay } from '../logic/flow';
import { Dizzy } from './common';

const pink = '#FF5A6E';

export function Reel({ clips, title, doneLabel, onDone }: ReelOverlay) {
  const app = useApp();
  const [i, setI] = useState(0);
  const [muted, setMuted] = useState(false);
  const [paused, setPaused] = useState(false);
  const [pos, setPos] = useState(0);
  const [failed, setFailed] = useState(false);
  const [loading, setLoading] = useState(true);
  const video = useRef<HTMLVideoElement>(null);
  const box = useRef<HTMLDivElement>(null);
  const seen = useRef({ at: 0, done: false });
  const clip = clips[i];
  const last = i === clips.length - 1;
  const liked = app.clips.liked.includes(clip.id);

  useEffect(() => {
    seen.current = { at: 0, done: false };
    setLoading(true);
    setPos(0);
    setFailed(false);
    setPaused(false);
    const v = video.current!;
    // Trình duyệt chặn tự phát có tiếng thì phát không tiếng.
    v.play().catch((e: DOMException) => {
      if (e.name !== 'NotAllowedError') return;
      v.muted = true;
      setMuted(true);
      v.play().catch(() => setPaused(true));
    });
  }, [i]);

  // at = 0: clip chưa kịp chạy (mạng chậm hoặc lỗi), không tính là lướt qua.
  const report = () => {
    if (seen.current.done || !seen.current.at || Date.now() - seen.current.at >= 3000) return;
    feedback(app.clips, clip, 'skip');
    app.changed();
  };
  const exit = () => {
    report();
    onDone();
  };
  const next = () => {
    if (last) return exit();
    report();
    setI(i + 1);
  };
  const toggle = () => {
    const v = video.current!;
    if (v.paused) void v.play();
    else v.pause();
  };
  const heart = () => {
    feedback(app.clips, clip, liked ? 'unheart' : 'heart');
    app.changed();
  };

  const keys = useRef<(e: KeyboardEvent) => void>(() => {});
  keys.current = (e) => {
    const onButton = (e.target as HTMLElement).closest?.('button');
    if (e.key === 'Escape') exit();
    else if (e.key === 'ArrowRight') next();
    else if (e.key === ' ' && !onButton) toggle();
    else if (e.key.toLowerCase() === 'm') setMuted(!muted);
    else return;
    e.preventDefault();
  };
  useEffect(() => {
    box.current!.focus();
    const f = (e: KeyboardEvent) => keys.current(e);
    addEventListener('keydown', f);
    return () => removeEventListener('keydown', f);
  }, []);

  return (
    <div className="reel fade" role="dialog" aria-modal aria-label={`Clip ${title}`} ref={box} tabIndex={-1} style={{ outline: 'none' }}>
      <div className="phone">
        <div className="bars" aria-hidden>
          {clips.map((c, k) => (
            <span key={c.id}>
              <i style={{ width: `${k < i ? 100 : k > i ? 0 : pos * 100}%` }} />
            </span>
          ))}
        </div>
        <video
          key={clip.id}
          ref={video}
          src={clipUrl(clip)}
          muted={muted}
          playsInline
          onClick={toggle}
          onPlay={() => setPaused(false)}
          onPause={() => setPaused(true)}
          onPlaying={() => {
            seen.current.at ||= Date.now();
            setLoading(false);
          }}
          onWaiting={() => setLoading(true)}
          onError={() => setFailed(true)}
          onEnded={next}
          onTimeUpdate={(e) => {
            const v = e.currentTarget;
            if (!v.duration) return;
            setPos(v.currentTime / v.duration);
            if (!seen.current.done && v.currentTime >= v.duration * 0.8) {
              seen.current.done = true;
              feedback(app.clips, clip, 'done');
              app.changed();
            }
          }}
        />
        {!last && <video key={`next-${clips[i + 1].id}`} src={clipUrl(clips[i + 1])} preload="auto" muted hidden />}
        {(failed || paused || loading) && (
          <div style={{ position: 'absolute', inset: 0, display: 'grid', placeItems: 'center', alignContent: 'center', gap: 12, pointerEvents: 'none' }}>
            {failed ? (
              <>
                <Dizzy face="worried" size={110} />
                <span role="alert">Không tải được clip. Kiểm tra mạng, hoặc bấm {last ? doneLabel : 'Tiếp'}.</span>
              </>
            ) : loading && !paused ? (
              <>
                <Dizzy face="reel" size={110} />
                <span role="status">Đang tải clip…</span>
              </>
            ) : (
              <Play size={64} fill="#fff" opacity={0.85} />
            )}
          </div>
        )}
        <div className="cap">
          <div className="sm" style={{ opacity: 0.8, fontWeight: 600 }}>
            {clipMeta(clip)}
          </div>
          <div style={{ fontSize: 20, fontWeight: 800, lineHeight: 1.25, marginTop: 4 }}>{clip.title}</div>
          {clip.author !== '—' && (
            <div className="sm" style={{ opacity: 0.8 }}>
              {clip.author}
            </div>
          )}
        </div>
      </div>
      <div className="panel">
        <p className="lbl">{clips.length > 1 ? `Clip ${i + 1}/${clips.length} ${title}` : `1 clip ${title}`}</p>
        <h2 className="h2 hide" style={{ fontSize: 22 }}>
          {clipWhy(clip, app.profile)}
        </h2>
        {!last && <p className="mut sm hide">Bấm Tiếp để xem clip sau, hoặc {doneLabel.toLowerCase()} luôn.</p>}
        <div className="flex wrap g8">
          <button className="btn white" onClick={next}>
            {last ? doneLabel : 'Tiếp'} <ArrowRight size={17} />
          </button>
          {!last && (
            <button className="btn ghost" onClick={exit}>
              <X size={17} /> {doneLabel} luôn
            </button>
          )}
          <button className={`ib ghost${liked ? ' heart-on' : ''}`} onClick={heart} aria-pressed={liked} aria-label="Thả tim nếu hợp" title={liked ? 'Bỏ tim' : 'Thả tim nếu hợp'}>
            <Heart size={19} fill={liked ? pink : 'none'} color={liked ? pink : '#fff'} />
          </button>
          <button className="ib ghost" onClick={() => setMuted(!muted)} aria-label={muted ? 'Bật tiếng' : 'Tắt tiếng'} title={muted ? 'Bật tiếng' : 'Tắt tiếng'}>
            {muted ? <VolumeX size={19} /> : <Volume2 size={19} />}
          </button>
          <button className="ib ghost" onClick={toggle} aria-label={paused ? 'Phát' : 'Dừng'} title={paused ? 'Phát' : 'Dừng'}>
            {paused ? <Play size={18} /> : <Pause size={18} />}
          </button>
        </div>
        <p className="mut sm hide">Phím tắt: mũi tên phải để qua clip, dấu cách để dừng, M tắt tiếng, Esc thoát.</p>
      </div>
    </div>
  );
}

/** Thẻ clip phát tại chỗ (màn Bộ động lực). */
export function ClipCard({ clip }: { clip: Clip }) {
  const app = useApp();
  const liked = app.clips.liked.includes(clip.id);
  return (
    <div className="flex g14 wrap" style={{ alignItems: 'flex-end' }}>
      <video src={clipUrl(clip)} controls loop playsInline preload="metadata" style={{ width: 200, aspectRatio: '9/16', background: '#0E1214', borderRadius: 16 }} />
      <div className="col g8" style={{ flex: '1 1 180px' }}>
        <b>{clip.title}</b>
        <span className="sm mut">{clipMeta(clip)}</span>
        <button
          className="btn b2"
          style={{ alignSelf: 'flex-start' }}
          aria-pressed={liked}
          onClick={() => {
            feedback(app.clips, clip, liked ? 'unheart' : 'heart');
            app.changed();
          }}
        >
          <Heart size={17} fill={liked ? pink : 'none'} color={liked ? pink : 'currentColor'} /> {liked ? 'Đã thả tim' : 'Thả tim'}
        </button>
        <span className="sm mut">Thả tim nếu hợp, Dizzy sẽ chọn thêm clip giống vậy. Lượt tim chỉ mình bạn thấy.</span>
      </div>
    </div>
  );
}
