// Xem clip động lực. Trước Focus: 3 clips (bấm X để vào học luôn). Lời nhắc: 1 clip.
// Không có nút "Không hợp": Dizzy học từ việc xem hết, thả tim, vào Focus sau khi xem, hay lướt qua.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';

import '../../data/options.dart';
import '../../data/store.dart';
import '../../logic/clip_store.dart';
import '../../logic/clips.dart';
import '../../theme.dart';
import '../widgets/common.dart';

String clipMeta(ClipItem c) => '${themeLabel[c.theme] ?? c.theme} · ${formatLabel[c.format] ?? c.format} · ${c.sec} giây';

class ReelScreen extends StatefulWidget {
  const ReelScreen({super.key, required this.clips, required this.onDone, this.title = 'trước giờ học', this.doneLabel = 'Vào học'});
  final List<ClipItem> clips;
  final VoidCallback onDone;
  final String title;
  final String doneLabel;
  @override
  State<ReelScreen> createState() => _ReelScreenState();
}

class _ReelScreenState extends State<ReelScreen> {
  int i = 0;
  VideoPlayerController? vc;
  bool muted = false;
  DateTime? startedAt; // null: clip chưa kịp chạy (mạng chậm hoặc lỗi)
  bool reportedDone = false;
  bool failed = false;

  ClipItem get clip => widget.clips[i];

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    _load();
  }

  @override
  void dispose() {
    _report();
    vc?.dispose();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  Future<void> _load() async {
    final old = vc, at = i, lib = context.appRead.library!;
    vc = null;
    failed = false;
    reportedDone = false;
    startedAt = null;
    await old?.dispose();
    VideoPlayerController? c;
    try {
      c = VideoPlayerController.file(await ClipCache.instance.get(lib.urlOf(widget.clips[at])));
      await c.initialize();
    } catch (_) {
      c?.dispose();
      if (mounted && at == i) setState(() => failed = true);
      return;
    }
    // Đã qua clip khác trong lúc chờ tải.
    if (!mounted || at != i) {
      c.dispose();
      return;
    }
    await c.setVolume(muted ? 0 : 1);
    c.addListener(_tick);
    await c.play();
    if (!mounted) return;
    startedAt = DateTime.now();
    setState(() => vc = c);
    // Tải sẵn clip kế tiếp để bấm qua là chạy ngay.
    if (at < widget.clips.length - 1) ClipCache.instance.get(lib.urlOf(widget.clips[at + 1])).ignore();
  }

  void _tick() {
    final c = vc;
    if (c == null || !c.value.isInitialized) return;
    final d = c.value.duration.inMilliseconds;
    if (!reportedDone && d > 0 && c.value.position.inMilliseconds >= d * .8) {
      reportedDone = true;
      final app = context.appRead;
      app.rec.feedback(clip, Signal.done);
      app.changed();
    }
    if (c.value.isCompleted && d > 0) {
      c.removeListener(_tick);
      _next();
    }
    if (mounted) setState(() {});
  }

  /// Rời clip trong chưa đầy 3 giây = lướt qua.
  void _report() {
    final at = startedAt;
    if (!reportedDone && at != null && DateTime.now().difference(at).inMilliseconds < 3000) {
      final app = context.appRead;
      app.rec.feedback(clip, Signal.skip);
      app.changed();
    }
  }

  void _next() {
    _report();
    if (i < widget.clips.length - 1) {
      setState(() => i++);
      _load();
    } else {
      widget.onDone();
    }
  }

  void _exit() {
    _report();
    reportedDone = true;
    widget.onDone();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final liked = app.clipState.liked.contains(clip.id);
    final c = vc;
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (c != null && c.value.isInitialized)
            GestureDetector(
              onTap: () => setState(() => c.value.isPlaying ? c.pause() : c.play()),
              child: Center(
                child: AspectRatio(aspectRatio: c.value.aspectRatio, child: VideoPlayer(c)),
              ),
            )
          else
            Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF1F3238), Color(0xFF0E1214)]),
              ),
              child: Center(
                child: failed
                    ? Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Dizzy(face: DizzyFace.worried, size: 110),
                          const SizedBox(height: 12),
                          const Text('Không tải được clip. Kiểm tra mạng nhé.', style: TextStyle(color: Colors.white)),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              TextButton(
                                style: TextButton.styleFrom(foregroundColor: Colors.white),
                                onPressed: () {
                                  _load();
                                  setState(() {});
                                },
                                child: const Text('Thử lại'),
                              ),
                              TextButton(
                                style: TextButton.styleFrom(foregroundColor: Colors.white),
                                onPressed: _exit,
                                child: Text(widget.doneLabel),
                              ),
                            ],
                          ),
                        ],
                      )
                    : const Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Dizzy(face: DizzyFace.reel, size: 120),
                          SizedBox(height: 12),
                          Text('Đang tải clip…', style: TextStyle(color: Colors.white70)),
                        ],
                      ),
              ),
            ),
          // Lớp tối phía dưới để chữ dễ đọc.
          const Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 260,
            // Chỉ để làm nền, không được chặn nút Thử lại nằm dưới nó.
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.transparent, Color(0xCC000000)]),
                ),
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                  child: Row(
                    children: [
                      for (var k = 0; k < widget.clips.length; k++)
                        Expanded(
                          child: Container(
                            height: 3,
                            margin: const EdgeInsets.symmetric(horizontal: 2),
                            decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2)),
                            alignment: Alignment.centerLeft,
                            child: FractionallySizedBox(
                              widthFactor: k < i
                                  ? 1
                                  : (k > i || c == null || !c.value.isInitialized || c.value.duration.inMilliseconds == 0)
                                  ? 0
                                  : (c.value.position.inMilliseconds / c.value.duration.inMilliseconds).clamp(0.0, 1.0),
                              child: Container(
                                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(2)),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 4, 12, 0),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: _exit,
                        tooltip: widget.doneLabel,
                        icon: const Icon(Icons.close, color: Colors.white),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(99)),
                        child: Text(
                          'Clip ${i + 1}/${widget.clips.length} ${widget.title}',
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12.5),
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 12, 20),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              clipMeta(clip),
                              style: const TextStyle(color: Colors.white70, fontSize: 12.5, fontWeight: FontWeight.w600),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              clip.title,
                              style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800, height: 1.25),
                            ),
                            if (clip.author != '—') Text(clip.author, style: const TextStyle(color: Colors.white70, fontSize: 12.5)),
                          ],
                        ),
                      ),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _side(liked ? Icons.favorite : Icons.favorite_border, liked ? 'Bỏ tim' : 'Thả tim', () {
                            HapticFeedback.lightImpact();
                            app.rec.feedback(clip, liked ? Signal.unheart : Signal.heart);
                            app.changed();
                          }, color: liked ? const Color(0xFFFF5A6E) : Colors.white),
                          const SizedBox(height: 10),
                          _side(muted ? Icons.volume_off : Icons.volume_up, muted ? 'Bật tiếng' : 'Tắt tiếng', () {
                            setState(() => muted = !muted);
                            vc?.setVolume(muted ? 0 : 1);
                          }),
                          const SizedBox(height: 16),
                          Material(
                            color: Colors.white,
                            shape: const CircleBorder(),
                            child: InkWell(
                              customBorder: const CircleBorder(),
                              onTap: _next,
                              child: Tooltip(
                                message: i < widget.clips.length - 1 ? 'Clip tiếp' : widget.doneLabel,
                                child: const SizedBox(width: 52, height: 52, child: Icon(Icons.arrow_forward, color: Color(0xFF1C2326))),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _side(IconData ic, String tip, VoidCallback onTap, {Color color = Colors.white}) => Material(
    color: Colors.white24,
    shape: const CircleBorder(),
    child: InkWell(
      customBorder: const CircleBorder(),
      onTap: onTap,
      child: Tooltip(
        message: tip,
        child: SizedBox(width: 46, height: 46, child: Icon(ic, color: color)),
      ),
    ),
  );
}

/// Thẻ clip nhỏ phát tại chỗ (màn Bộ động lực).
class ClipCard extends StatefulWidget {
  const ClipCard({super.key, required this.clip, required this.liked, required this.onHeart});
  final ClipItem clip;
  final bool liked;
  final VoidCallback onHeart;
  @override
  State<ClipCard> createState() => _ClipCardState();
}

class _ClipCardState extends State<ClipCard> {
  VideoPlayerController? vc;
  bool loading = false;

  @override
  void dispose() {
    vc?.dispose();
    super.dispose();
  }

  Future<void> _play() async {
    if (vc != null) {
      vc!.value.isPlaying ? vc!.pause() : vc!.play();
      setState(() {});
      return;
    }
    setState(() => loading = true);
    final url = context.appRead.library!.urlOf(widget.clip);
    VideoPlayerController? c;
    try {
      c = VideoPlayerController.file(await ClipCache.instance.get(url));
      await c.initialize();
      await c.setLooping(true);
      if (!mounted) throw StateError('Đã rời màn');
      await c.play();
      setState(() => vc = c);
    } catch (_) {
      c?.dispose();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Không tải được clip. Kiểm tra mạng nhé.')));
    }
    if (mounted) setState(() => loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tok;
    final c = vc;
    return ClipRRect(
      borderRadius: BorderRadius.circular(R.card),
      child: Container(
        height: 300,
        color: const Color(0xFF1F3238),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (c != null)
              FittedBox(
                fit: BoxFit.cover,
                child: SizedBox(width: c.value.size.width, height: c.value.size.height, child: VideoPlayer(c)),
              ),
            if (c == null)
              Center(
                child: loading ? const CircularProgressIndicator(color: Colors.white) : const Icon(Icons.play_circle_fill, color: Colors.white, size: 64),
              ),
            Positioned.fill(
              child: Material(
                color: Colors.transparent,
                child: InkWell(onTap: _play),
              ),
            ),
            Positioned(
              left: 14,
              right: 70,
              bottom: 14,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.clip.title,
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16, shadows: [Shadow(blurRadius: 8)]),
                  ),
                  Text(
                    clipMeta(widget.clip),
                    style: const TextStyle(color: Colors.white70, fontSize: 12, shadows: [Shadow(blurRadius: 8)]),
                  ),
                ],
              ),
            ),
            Positioned(
              right: 10,
              bottom: 10,
              child: IconButton.filled(
                tooltip: widget.liked ? 'Bỏ tim' : 'Thả tim',
                style: IconButton.styleFrom(backgroundColor: Colors.white24),
                onPressed: widget.onHeart,
                icon: Icon(widget.liked ? Icons.favorite : Icons.favorite_border, color: widget.liked ? const Color(0xFFFF5A6E) : t.onSlate),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
