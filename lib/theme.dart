// Màu, chữ, bo góc lấy đúng từ bộ thiết kế "DisGret Flow" (CSS .lt và .dk).
import 'package:flutter/material.dart';

@immutable
class Tok extends ThemeExtension<Tok> {
  const Tok({
    required this.bg,
    required this.card,
    required this.line,
    required this.ink,
    required this.ink2,
    required this.slate,
    required this.slate2,
    required this.ring,
    required this.green,
    required this.greenT,
    required this.miss,
    required this.cell,
    required this.red,
    required this.redT,
    required this.amber,
    required this.amberT,
    required this.pri,
    required this.onPri,
    required this.onSlate,
    required this.scrim,
    required this.skyTop,
    required this.skyBottom,
    required this.sea1,
    required this.sea2,
    required this.sea3,
    required this.dark,
  });

  final Color bg, card, line, ink, ink2, slate, slate2, ring, green, greenT, miss, cell;
  final Color red, redT, amber, amberT, pri, onPri, onSlate, scrim;
  final Color skyTop, skyBottom, sea1, sea2, sea3;
  final bool dark;

  static const light = Tok(
    bg: Color(0xFFEFEDE8),
    card: Color(0xFFF8F7F4),
    line: Color(0xFFE2DFD8),
    ink: Color(0xFF1C2326),
    ink2: Color(0xFF5F6668),
    slate: Color(0xFF1F3238),
    slate2: Color(0xFF34535A),
    ring: Color(0xFF1F3238),
    green: Color(0xFF3A9A55),
    greenT: Color(0x1F3A9A55),
    miss: Color(0xFFC4BFB7),
    cell: Color(0xFFE8E5DF),
    red: Color(0xFFC2453D),
    redT: Color(0x1AC2453D),
    amber: Color(0xFF9A6412),
    amberT: Color(0x21B7791F),
    pri: Color(0xFF1F3238),
    onPri: Color(0xFFF3F5F4),
    onSlate: Color(0xFFF3F5F4),
    scrim: Color(0x73141A1C),
    skyTop: Color(0xFFE9EFF2),
    skyBottom: Color(0xFFD7E5EC),
    sea1: Color(0xFF6AA3C1),
    sea2: Color(0xFF3F7FA3),
    sea3: Color(0xFF265F82),
    dark: false,
  );

  static const darkTok = Tok(
    bg: Color(0xFF0E1214),
    card: Color(0xFF161C1F),
    line: Color(0xFF263034),
    ink: Color(0xFFE7EBEB),
    ink2: Color(0xFFA3ACAE),
    slate: Color(0xFF2A434A),
    slate2: Color(0xFF47707A),
    ring: Color(0xFF8CC0C9),
    green: Color(0xFF4CB46A),
    greenT: Color(0x294CB46A),
    miss: Color(0xFF46525A),
    cell: Color(0xFF1F272A),
    red: Color(0xFFE7766D),
    redT: Color(0x24E7766D),
    amber: Color(0xFFE9B35E),
    amberT: Color(0x24E9B35E),
    pri: Color(0xFFE7EBEB),
    onPri: Color(0xFF0E1214),
    onSlate: Color(0xFFF3F5F4),
    scrim: Color(0x99000000),
    skyTop: Color(0xFF0F1A22),
    skyBottom: Color(0xFF14263A),
    sea1: Color(0xFF1E4660),
    sea2: Color(0xFF173A52),
    sea3: Color(0xFF0F2A3D),
    dark: true,
  );

  @override
  Tok copyWith() => this;

  @override
  Tok lerp(Tok? other, double t) => t < .5 ? this : (other ?? this);
}

extension TokX on BuildContext {
  Tok get tok => Theme.of(this).extension<Tok>()!;
  TextTheme get tx => Theme.of(this).textTheme;
}

class R {
  static const card = 20.0;
  static const pill = 999.0;
  static const tile = 16.0;
}

ThemeData buildTheme(Tok t) {
  final base = ThemeData(
    useMaterial3: true,
    brightness: t.dark ? Brightness.dark : Brightness.light,
    fontFamily: 'Jakarta',
    scaffoldBackgroundColor: t.bg,
    colorScheme: ColorScheme.fromSeed(
      seedColor: t.slate,
      brightness: t.dark ? Brightness.dark : Brightness.light,
      surface: t.bg,
      primary: t.pri,
      onPrimary: t.onPri,
      error: t.red,
    ),
    extensions: [t],
  );
  TextStyle s(double size, FontWeight w, {double ls = 0, double h = 1.35, Color? c}) =>
      TextStyle(fontFamily: 'Jakarta', fontSize: size, fontWeight: w, letterSpacing: ls, height: h, color: c ?? t.ink);
  return base.copyWith(
    textTheme: TextTheme(
      displaySmall: s(34, FontWeight.w800, ls: -1, h: 1.1),
      headlineMedium: s(27, FontWeight.w800, ls: -.8, h: 1.15),
      headlineSmall: s(22, FontWeight.w800, ls: -.5, h: 1.2),
      titleLarge: s(18, FontWeight.w800, ls: -.36),
      titleMedium: s(15, FontWeight.w700),
      titleSmall: s(14, FontWeight.w700),
      bodyLarge: s(15, FontWeight.w500, h: 1.45),
      bodyMedium: s(14, FontWeight.w500, h: 1.45),
      bodySmall: s(12.5, FontWeight.w500, h: 1.4, c: t.ink2),
      labelLarge: s(14, FontWeight.w700),
      labelMedium: s(12.5, FontWeight.w700),
      labelSmall: s(11.5, FontWeight.w700, ls: 1.4, c: t.ink2),
    ),
    dividerColor: t.line,
    snackBarTheme: SnackBarThemeData(
      backgroundColor: t.slate,
      contentTextStyle: TextStyle(fontFamily: 'Jakarta', color: t.onSlate, fontWeight: FontWeight.w600),
      actionTextColor: const Color(0xFFFFD166),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: t.card,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    ),
    switchTheme: SwitchThemeData(
      trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? t.green : t.miss),
      thumbColor: const WidgetStatePropertyAll(Colors.white),
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: t.card,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: t.line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: t.line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: t.ring, width: 2),
      ),
      hintStyle: TextStyle(color: t.ink2, fontWeight: FontWeight.w500),
    ),
  );
}
