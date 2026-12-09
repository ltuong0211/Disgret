// Khung app: mở đầu → 5 tab (Trang chủ, Thói quen, [Focus], Lịch, Cửa hàng Gret).
import 'package:flutter/material.dart';

import 'data/store.dart';
import 'logic/clips.dart';
import 'logic/focus.dart';
import 'logic/native.dart';
import 'logic/reminders.dart';
import 'theme.dart';
import 'ui/calendar/calendar.dart';
import 'ui/focus/focus.dart';
import 'ui/focus/reel.dart';
import 'ui/habits/habits.dart';
import 'ui/home/home.dart';
import 'ui/mood/mood.dart';
import 'ui/onboarding/onboarding.dart';
import 'ui/shop/shop.dart';
import 'ui/widgets/hold.dart';

final navKey = GlobalKey<NavigatorState>();

class DisGretApp extends StatelessWidget {
  const DisGretApp({super.key, required this.state, this.launchPayload});
  final AppState state;
  final String? launchPayload;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      state: state,
      child: Builder(
        builder: (context) {
          final mode = switch (context.app.profile.themeMode) {
            'light' => ThemeMode.light,
            'dark' => ThemeMode.dark,
            _ => ThemeMode.system,
          };
          return MaterialApp(
            title: 'DisGret',
            debugShowCheckedModeBanner: false,
            navigatorKey: navKey,
            theme: buildTheme(Tok.light),
            darkTheme: buildTheme(Tok.darkTok),
            themeMode: mode,
            home: context.app.profile.onboarded ? Shell(launchPayload: launchPayload) : const Onboarding(),
          );
        },
      ),
    );
  }
}

class Shell extends StatefulWidget {
  const Shell({super.key, this.launchPayload});
  final String? launchPayload;
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> with WidgetsBindingObserver {
  int tab = 0;
  double hold = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    Reminders.onTap = _handlePayload;
    NativeBridge.onPause(_onPause);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final pending = await NativeBridge.initialPause();
      if (pending != null) {
        _onPause(pending);
      } else if (widget.launchPayload != null) {
        _handlePayload(widget.launchPayload!);
      } else {
        _maybeAskMood();
      }
      if (mounted) Reminders.reschedule(context.appRead, inFocus: FocusSession.instance.active);
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.resumed && mounted) {
      context.appRead.changed(); // làm mới ngày (qua 03:00) và giờ rảnh
      _maybeAskMood();
    } else if (s == AppLifecycleState.paused && mounted) {
      context.appRead.flush();
    }
  }

  void _maybeAskMood() {
    final app = context.appRead;
    if (app.shouldAskMood) {
      app.markMoodPromptShown();
      navKey.currentState?.push(MaterialPageRoute<void>(builder: (_) => const MoodAskScreen()));
    }
  }

  void _onPause(String pkg) {
    if (!FocusSession.instance.active) return;
    navKey.currentState?.push(MaterialPageRoute<void>(fullscreenDialog: true, builder: (_) => PauseScreen(package: pkg)));
  }

  void _handlePayload(String payload) {
    final nav = navKey.currentState;
    if (nav == null) return;
    final app = context.appRead;
    if (payload.startsWith('mood')) {
      final score = int.tryParse(payload.split(':').last);
      nav.push(MaterialPageRoute<void>(builder: (_) => score == null ? const MoodAskScreen() : MoodDetailScreen(score: score)));
    } else if (payload == 'clip') {
      // Lời nhắc bước 2: một clip ngắn (≤45 giây), rồi vào Focus nếu muốn.
      final c = app.rec.pick(1, app.profile, mood: app.moodToday, ctx: ClipCtx.notif);
      if (c.isEmpty) return;
      nav.push(
        MaterialPageRoute<void>(
          fullscreenDialog: true,
          builder: (ctx) => ReelScreen(
            clips: c,
            title: 'Dizzy gửi bạn',
            doneLabel: 'Vào học',
            onDone: () => Navigator.of(ctx).pushReplacement(
              MaterialPageRoute<void>(
                builder: (_) => FocusSetupScreen(seen: c, seenAt: DateTime.now()),
              ),
            ),
          ),
        ),
      );
    } else if (payload == 'focus' && FocusSession.instance.active) {
      nav.push(MaterialPageRoute<void>(builder: (_) => const FocusRunScreen()));
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final t = context.tok;
    final p = app.profile;
    final tour = p.tourPending ? (_tourStep ?? 0) : null;
    final pages = [HomeTab(tourStep: tour, onTourNext: _nextTour), const HabitsTab(), const SizedBox.shrink(), const CalendarTab(), const ShopTab()];
    return Scaffold(
      extendBody: true,
      body: IndexedStack(index: tab, children: pages),
      bottomNavigationBar: ListenableBuilder(
        listenable: FocusSession.instance,
        builder: (context, _) {
          final active = FocusSession.instance.active;
          return Container(
            decoration: BoxDecoration(
              color: t.card,
              border: Border(top: BorderSide(color: t.line)),
            ),
            child: SafeArea(
              top: false,
              child: SizedBox(
                height: 70,
                child: Row(
                  children: [
                    _nav(0, Icons.home_outlined, Icons.home, 'Trang chủ'),
                    _nav(1, Icons.bar_chart_outlined, Icons.bar_chart, 'Thói quen'),
                    Expanded(
                      child: Center(
                        child: active
                            ? Semantics(
                                button: true,
                                label: 'Mở phiên Focus đang chạy',
                                child: GestureDetector(
                                  onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const FocusRunScreen())),
                                  child: Container(
                                    width: 58,
                                    height: 58,
                                    decoration: BoxDecoration(color: t.green, shape: BoxShape.circle),
                                    child: const Icon(Icons.timer, color: Colors.white),
                                  ),
                                ),
                              )
                            : HoldButton(
                                size: 58,
                                icon: Icons.bolt_rounded,
                                label: 'Giữ 3 giây để vào Focus',
                                onProgress: (v) => setState(() => hold = v),
                                onDone: () {
                                  setState(() => hold = 0);
                                  if (tour == 0) _nextTour();
                                  startFocusFlow(context);
                                },
                              ),
                      ),
                    ),
                    _nav(3, Icons.calendar_month_outlined, Icons.calendar_month, 'Lịch'),
                    _nav(4, Icons.storefront_outlined, Icons.storefront, 'Cửa hàng'),
                  ],
                ),
              ),
            ),
          );
        },
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: hold > 0 && hold < 1
          ? Padding(
              padding: const EdgeInsets.only(bottom: 20),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(color: t.ink, borderRadius: BorderRadius.circular(999)),
                child: Text(
                  '${(hold * 3).toStringAsFixed(1).replaceAll('.', ',')} giây · thả tay là huỷ',
                  style: TextStyle(color: t.bg, fontWeight: FontWeight.w700),
                ),
              ),
            )
          : null,
    );
  }

  int? _tourStep;
  void _nextTour() {
    final app = context.appRead;
    setState(() {
      final n = (_tourStep ?? 0) + 1;
      if (n >= 3) {
        _tourStep = null;
        app.profile.tourPending = false;
        app.changed();
      } else {
        _tourStep = n;
      }
    });
  }

  Widget _nav(int i, IconData off, IconData on, String label) {
    final t = context.tok;
    final sel = tab == i;
    return Expanded(
      child: Semantics(
        selected: sel,
        button: true,
        label: label,
        child: InkWell(
          onTap: () => setState(() => tab = i),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(sel ? on : off, color: sel ? t.pri : t.slate2),
              const SizedBox(height: 2),
              ExcludeSemantics(
                child: Text(
                  label,
                  maxLines: 1,
                  style: TextStyle(fontSize: 11, fontWeight: sel ? FontWeight.w800 : FontWeight.w600, color: sel ? t.pri : t.slate2),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
