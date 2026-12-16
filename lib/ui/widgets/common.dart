// Khối giao diện dùng chung, vẽ theo bộ thiết kế: thẻ bo 20, nút viên thuốc, ô chọn có viền đậm khi chọn.
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../theme.dart';
import '../shop/art.dart';

enum DizzyFace { happy, cheer, sad, calm, excited, worried, wink, ask, proud, hug, reel, gentle, notice, think }

const lureColors = {'gold': '#FFD166', 'coral': '#FF8FB1', 'jade': '#6EE7C8', 'violet': '#B79CFF'};

/// Dizzy, có thể đeo phụ kiện: [wear] gồm hat, eyes, neck, lure (id trong Cửa hàng).
class Dizzy extends StatelessWidget {
  const Dizzy({super.key, this.face = DizzyFace.happy, this.size = 110, this.bob = true, this.wear});
  final DizzyFace face;
  final double size;
  final bool bob;
  final Map<String, String>? wear;

  static final _faces = <DizzyFace, Future<String>>{};

  static String dress(String svg, Map<String, String> w) {
    final lure = lureColors[w['lure']] ?? lureColors['gold']!;
    var out = svg.replaceAll('#FFD166', lure);
    final hat = w['hat'] ?? '';
    final end = out.lastIndexOf('</svg>');
    final b = StringBuffer(out.substring(0, end));
    for (final k in [w['neck'], w['eyes']]) {
      if (k != null) b.write(accessoryArt[k] ?? '');
    }
    if (hat.isNotEmpty && hat != 'bow') {
      b.write(accessoryArt[hat] ?? '');
      // Cần đèn lồng luôn nằm trên mũ.
      b.write('<path d="M64 46 C62 26 72 18 86 22" stroke="#3B4FC4" stroke-width="4.6" fill="none" stroke-linecap="round"/>'
          '<circle cx="86" cy="23" r="9.5" fill="$lure"/><circle cx="83" cy="20" r="3" fill="#fff" opacity=".7"/>');
    }
    if (hat == 'bow') b.write(accessoryArt['bow']);
    b.write('</svg>');
    return b.toString();
  }

  @override
  Widget build(BuildContext context) {
    final w = wear ?? const {};
    final plain = w.values.every((v) => v.isEmpty || v == 'gold');
    final Widget img;
    if (plain) {
      img = SvgPicture.asset('assets/dizzy/${face.name}.svg', width: size, height: size, semanticsLabel: 'Dizzy, cá đèn lồng');
    } else {
      final src = _faces.putIfAbsent(face, () => rootBundle.loadString('assets/dizzy/${face.name}.svg'));
      img = SizedBox(
        width: size,
        height: size,
        child: FutureBuilder<String>(
          future: src,
          builder: (_, snap) => snap.hasData
              ? SvgPicture.string(dress(snap.data!, w), width: size, height: size, semanticsLabel: 'Dizzy, cá đèn lồng')
              : SvgPicture.asset('assets/dizzy/${face.name}.svg', width: size, height: size),
        ),
      );
    }
    if (!bob) return img;
    return _Bob(child: img);
  }
}

class _Bob extends StatefulWidget {
  const _Bob({required this.child});
  final Widget child;
  @override
  State<_Bob> createState() => _BobState();
}

class _BobState extends State<_Bob> with SingleTickerProviderStateMixin {
  late final c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2600))..repeat(reverse: true);
  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.of(context).disableAnimations) return widget.child;
    return AnimatedBuilder(
      animation: c,
      builder: (_, child) => Transform.translate(offset: Offset(0, -5 * Curves.easeInOut.transform(c.value)), child: child),
      child: widget.child,
    );
  }
}

const sceneWaves = <String, List<Color>?>{
  'day': [Color(0xFF6AA3C1), Color(0xFF3F7FA3), Color(0xFF265F82)],
  'night': [Color(0xFF1E4660), Color(0xFF173A52), Color(0xFF0F2A3D)],
  'rain': [Color(0xFF6F8D9C), Color(0xFF587887), Color(0xFF405F6E)],
  'sunset': [Color(0xFFE89A8A), Color(0xFFC06D80), Color(0xFF8A4A6E)],
  'forest': [Color(0xFF8DB3A6), Color(0xFF6A978A), Color(0xFF4E7A6E)],
  'reef': null,
  'tet': [Color(0xFF6AA3C1), Color(0xFF3F7FA3), Color(0xFF265F82)],
  'aurora': [Color(0xFF1C3F66), Color(0xFF163353), Color(0xFF0E2440)],
};
const _skyBottom = {
  'day': Color(0xFFD7E5EC), 'night': Color(0xFF14263A), 'rain': Color(0xFFA9B6BF), 'sunset': Color(0xFFDD8392),
  'forest': Color(0xFFCBDBD1), 'reef': Color(0xFF2A7FA8), 'tet': Color(0xFFFFE1C0), 'aurora': Color(0xFF16305A),
};

String _sceneSvg(String body) => '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 390 240" preserveAspectRatio="xMidYMid slice">$body</svg>';

/// Bầu trời và ba lớp sóng theo cảnh quan ([scene]: day, night, rain, sunset, forest, reef, tet, aurora).
class Sea extends StatefulWidget {
  const Sea({super.key, this.height = 200, this.night = false, this.child, this.calm = false, this.scene});
  final double height;
  final bool night;
  final bool calm;
  final String? scene;
  final Widget? child;
  @override
  State<Sea> createState() => _SeaState();
}

class _SeaState extends State<Sea> with SingleTickerProviderStateMixin {
  late final c = AnimationController(vsync: this, duration: const Duration(seconds: 9))..repeat();
  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tok;
    var scene = widget.scene ?? (widget.night ? 'night' : 'day');
    if (scene == 'day' && t.dark) scene = 'night';
    if (!sceneSky.containsKey(scene)) scene = 'day';
    final still = MediaQuery.of(context).disableAnimations;
    return SizedBox(
      height: widget.height,
      child: LayoutBuilder(builder: (context, box) {
        // Màn cao (Focus, khoảng dừng): bầu trời bám mép trên, phần dưới tô màu chân trời.
        final tall = box.maxHeight > box.maxWidth * .9;
        return Stack(
          fit: StackFit.expand,
          children: [
            ColoredBox(color: _skyBottom[scene]!),
            SvgPicture.string(
              _sceneSvg(sceneSky[scene]!),
              fit: tall ? BoxFit.fitWidth : BoxFit.cover,
              alignment: Alignment.topCenter,
              excludeFromSemantics: true,
            ),
            AnimatedBuilder(
              animation: c,
              builder: (_, _) => CustomPaint(painter: _SeaPainter(still ? 0 : c.value, sceneWaves[scene], widget.calm)),
            ),
            if (!tall && sceneFx[scene] != null) SvgPicture.string(_sceneSvg(sceneFx[scene]!), fit: BoxFit.cover, excludeFromSemantics: true),
            ?widget.child,
          ],
        );
      }),
    );
  }
}

class _SeaPainter extends CustomPainter {
  _SeaPainter(this.v, this.waves, this.calm);
  final double v;
  final List<Color>? waves;
  final bool calm;

  @override
  void paint(Canvas canvas, Size s) {
    final waves = this.waves;
    if (waves == null) return; // Rạn san hô: đã ở dưới nước
    final ys = [.59, .69, .825];
    final amps = calm ? [4.0, 5.0, 3.0] : [6.0, 8.0, 5.0];
    for (var i = 0; i < 3; i++) {
      final p = Path();
      final y = s.height * ys[i];
      final shift = (i.isEven ? v : -v) * s.width / 2;
      p.moveTo(0, s.height);
      for (double x = 0; x <= s.width; x += 6) {
        p.lineTo(x, y + sin((x + shift) / s.width * 4 * pi) * amps[i]);
      }
      p.lineTo(s.width, s.height);
      p.close();
      canvas.drawPath(p, Paint()..color = waves[i].withValues(alpha: i == 0 ? .92 : 1));
    }
    final fish = Paint()..color = const Color(0xFFF3F5F4).withValues(alpha: .35);
    for (final (fx, fy) in [(.12, .88), (.55, .93), (.78, .8)]) {
      final x = (fx * s.width + v * 40) % s.width, y = fy * s.height;
      canvas.drawOval(Rect.fromCenter(center: Offset(x, y), width: 16, height: 7), fish);
      canvas.drawPath(
        Path()
          ..moveTo(x + 8, y)
          ..lineTo(x + 14, y - 4)
          ..lineTo(x + 14, y + 4)
          ..close(),
        fish,
      );
    }
  }

  @override
  bool shouldRepaint(_SeaPainter o) => o.v != v || o.waves != waves || o.calm != calm;
}

class CardBox extends StatelessWidget {
  const CardBox({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.color, this.onTap});
  final Widget child;
  final EdgeInsets padding;
  final Color? color;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final t = context.tok;
    final box = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? t.card,
        borderRadius: BorderRadius.circular(R.card),
        border: Border.all(color: t.line),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: t.dark ? .35 : .05),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: child,
    );
    if (onTap == null) return box;
    return GestureDetector(onTap: onTap, child: box);
  }
}

class Lbl extends StatelessWidget {
  const Lbl(this.text, {super.key, this.color});
  final String text;
  final Color? color;
  @override
  Widget build(BuildContext context) => Text(text.toUpperCase(), style: context.tx.labelSmall?.copyWith(color: color));
}

/// Nút chính: viên thuốc màu đá phiến, cao 54.
class BigButton extends StatelessWidget {
  const BigButton(this.label, {super.key, this.onPressed, this.icon, this.color, this.fg, this.outline = false});
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Color? color;
  final Color? fg;
  final bool outline;

  @override
  Widget build(BuildContext context) {
    final t = context.tok;
    final bg = outline ? Colors.transparent : (color ?? t.pri);
    final f = outline ? t.ink : (fg ?? t.onPri);
    return SizedBox(
      height: 54,
      width: double.infinity,
      child: TextButton(
        onPressed: onPressed == null
            ? null
            : () {
                HapticFeedback.selectionClick();
                onPressed!();
              },
        style: TextButton.styleFrom(
          backgroundColor: onPressed == null ? t.miss : bg,
          foregroundColor: f,
          disabledForegroundColor: t.onPri,
          shape: StadiumBorder(side: outline ? BorderSide(color: t.line) : BorderSide.none),
          textStyle: const TextStyle(fontFamily: 'Jakarta', fontSize: 15.5, fontWeight: FontWeight.w700),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[Icon(icon, size: 19), const SizedBox(width: 8)],
            Flexible(
              child: Text(label, textAlign: TextAlign.center, overflow: TextOverflow.ellipsis),
            ),
          ],
        ),
      ),
    );
  }
}

class SmallButton extends StatelessWidget {
  const SmallButton(this.label, {super.key, this.onPressed, this.icon, this.filled = false, this.color});
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool filled;
  final Color? color;
  @override
  Widget build(BuildContext context) {
    final t = context.tok;
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        minimumSize: const Size(44, 40),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        backgroundColor: filled ? (color ?? t.pri) : Colors.transparent,
        foregroundColor: filled ? t.onPri : (color ?? t.ink),
        shape: StadiumBorder(side: filled ? BorderSide.none : BorderSide(color: t.line)),
        textStyle: const TextStyle(fontFamily: 'Jakarta', fontSize: 13, fontWeight: FontWeight.w700),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[Icon(icon, size: 17), const SizedBox(width: 6)],
          Text(label),
        ],
      ),
    );
  }
}

class RoundIcon extends StatelessWidget {
  const RoundIcon(this.icon, {super.key, this.onTap, this.tooltip, this.filled = true, this.size = 44});
  final IconData icon;
  final VoidCallback? onTap;
  final String? tooltip;
  final bool filled;
  final double size;
  @override
  Widget build(BuildContext context) {
    final t = context.tok;
    return Tooltip(
      message: tooltip ?? '',
      child: Material(
        color: filled ? t.card : Colors.transparent,
        shape: CircleBorder(side: filled ? BorderSide(color: t.line) : BorderSide.none),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: size,
            height: size,
            child: Icon(icon, size: 20, color: t.ink),
          ),
        ),
      ),
    );
  }
}

/// Ô chọn trong bộ câu hỏi: viền đậm và dấu tick khi được chọn.
class OptionTile extends StatelessWidget {
  const OptionTile({
    super.key,
    required this.title,
    this.sub = '',
    this.icon,
    required this.selected,
    required this.onTap,
    this.multi = true,
    this.trailing,
    this.enabled = true,
  });
  final String title;
  final String sub;
  final IconData? icon;
  final bool selected;
  final VoidCallback onTap;
  final bool multi;
  final Widget? trailing;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final t = context.tok;
    return Semantics(
      selected: selected,
      button: true,
      child: Opacity(
        opacity: enabled || selected ? 1 : .45,
        child: GestureDetector(
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: t.card,
              borderRadius: BorderRadius.circular(R.tile),
              border: Border.all(color: selected ? t.ring : t.line, width: selected ? 2 : 1),
            ),
            child: Row(
              children: [
                if (icon != null) ...[
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(color: t.cell, borderRadius: BorderRadius.circular(10)),
                    child: Icon(icon, size: 19, color: t.ink),
                  ),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: context.tx.titleSmall),
                      if (sub.isNotEmpty) Text(sub, style: context.tx.bodySmall),
                    ],
                  ),
                ),
                ?trailing,
                const SizedBox(width: 8),
                _Mark(selected: selected, multi: multi),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Mark extends StatelessWidget {
  const _Mark({required this.selected, required this.multi});
  final bool selected;
  final bool multi;
  @override
  Widget build(BuildContext context) {
    final t = context.tok;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        color: selected ? t.green : Colors.transparent,
        shape: multi ? BoxShape.rectangle : BoxShape.circle,
        borderRadius: multi ? BorderRadius.circular(6) : null,
        border: Border.all(color: selected ? t.green : t.miss, width: 1.6),
      ),
      child: selected ? const Icon(Icons.check, size: 15, color: Colors.white) : null,
    );
  }
}

class ChoiceChipX extends StatelessWidget {
  const ChoiceChipX(this.label, {super.key, required this.selected, required this.onTap, this.icon});
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;
  @override
  Widget build(BuildContext context) {
    final t = context.tok;
    return Semantics(
      selected: selected,
      button: true,
      child: GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          constraints: const BoxConstraints(minHeight: 36),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? t.pri : t.card,
            borderRadius: BorderRadius.circular(R.pill),
            border: Border.all(color: selected ? t.pri : t.line),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[Icon(icon, size: 15, color: selected ? t.onPri : t.ink), const SizedBox(width: 6)],
              Text(
                label,
                style: TextStyle(fontFamily: 'Jakarta', fontSize: 13, fontWeight: FontWeight.w700, color: selected ? t.onPri : t.ink),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class Segmented extends StatelessWidget {
  const Segmented({super.key, required this.items, required this.index, required this.onChanged});
  final List<String> items;
  final int index;
  final ValueChanged<int> onChanged;
  @override
  Widget build(BuildContext context) {
    final t = context.tok;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: t.cell, borderRadius: BorderRadius.circular(R.pill)),
      child: Row(
        children: [
          for (var i = 0; i < items.length; i++)
            Expanded(
              child: Semantics(
                selected: i == index,
                button: true,
                child: GestureDetector(
                  onTap: () => onChanged(i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    height: 38,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: i == index ? t.card : Colors.transparent,
                      borderRadius: BorderRadius.circular(R.pill),
                      boxShadow: i == index ? [BoxShadow(color: Colors.black.withValues(alpha: .06), blurRadius: 6)] : null,
                    ),
                    child: Text(
                      items[i],
                      style: TextStyle(fontFamily: 'Jakarta', fontWeight: FontWeight.w700, fontSize: 13.5, color: i == index ? t.ink : t.ink2),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Vòng tick tròn bên phải mỗi dòng việc.
class TickCircle extends StatelessWidget {
  const TickCircle({super.key, required this.done, this.onTap, this.label = ''});
  final bool done;
  final VoidCallback? onTap;
  final String label;
  @override
  Widget build(BuildContext context) {
    final t = context.tok;
    return Semantics(
      checked: done,
      label: label,
      button: true,
      child: InkResponse(
        onTap: onTap == null
            ? null
            : () {
                HapticFeedback.lightImpact();
                onTap!();
              },
        radius: 24,
        child: SizedBox(
          width: 44,
          height: 44,
          child: Center(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: 26,
              height: 26,
              decoration: BoxDecoration(
                color: done ? t.green : Colors.transparent,
                shape: BoxShape.circle,
                border: Border.all(color: done ? t.green : t.miss, width: 1.8),
              ),
              child: done ? const Icon(Icons.check, size: 16, color: Colors.white) : null,
            ),
          ),
        ),
      ),
    );
  }
}

/// Nút đếm của việc nhiều lần: vòng đầy dần theo số lần, bấm +1, đủ thì thành dấu ✓.
class CounterButton extends StatelessWidget {
  const CounterButton({super.key, required this.n, required this.goal, required this.unit, required this.label, required this.onTap});
  final int n;
  final int goal;
  final String unit;
  final String label;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final t = context.tok;
    final full = n >= goal;
    return Semantics(
      button: true,
      label: full ? 'Đã đủ $goal $unit: $label. Chạm để làm lại từ đầu' : 'Thêm 1 $unit: $label, đang $n/$goal',
      excludeSemantics: true,
      onTap: onTap,
      child: InkResponse(
        onTap: () {
          HapticFeedback.lightImpact();
          onTap();
        },
        radius: 26,
        child: SizedBox(
          width: 48,
          height: 48,
          child: Center(
            child: ProgressRing(
              value: n / goal,
              size: 40,
              stroke: 4,
              color: t.green,
              child: full
                  ? Icon(Icons.check, size: 18, color: t.green)
                  : n == 0
                  ? Icon(Icons.add, size: 18, color: t.ink)
                  : Text('$n', style: context.tx.labelLarge?.copyWith(fontWeight: FontWeight.w800)),
            ),
          ),
        ),
      ),
    );
  }
}

/// Thanh tiến độ chia ô, mỗi ô là một lần.
class Pips extends StatelessWidget {
  const Pips({super.key, required this.n, required this.goal});
  final int n;
  final int goal;
  @override
  Widget build(BuildContext context) {
    final t = context.tok;
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        children: [
          for (var i = 0; i < goal; i++)
            Expanded(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                height: 5,
                margin: EdgeInsets.only(right: i == goal - 1 ? 0 : (goal > 15 ? 1 : 3)),
                decoration: BoxDecoration(color: i < n ? t.green : t.cell, borderRadius: BorderRadius.circular(3)),
              ),
            ),
        ],
      ),
    );
  }
}

/// Chọn tick một lần hay đếm số lần, kèm số lần và đơn vị.
class GoalPicker extends StatelessWidget {
  const GoalPicker({super.key, required this.goal, required this.unit, required this.onGoal});
  final int goal;
  final TextEditingController unit;
  final ValueChanged<int> onGoal;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Lbl('Cách đánh dấu'),
      const SizedBox(height: 8),
      Wrap(
        spacing: 8,
        children: [
          ChoiceChipX('Tick 1 lần', selected: goal == 1, onTap: () => onGoal(1)),
          ChoiceChipX('Đếm số lần', selected: goal > 1, onTap: () => goal == 1 ? onGoal(8) : null),
        ],
      ),
      if (goal > 1) ...[
        const SizedBox(height: 8),
        Row(
          children: [
            RoundIcon(Icons.remove, size: 36, tooltip: 'Bớt 1', onTap: goal <= 2 ? null : () => onGoal(goal - 1)),
            SizedBox(
              width: 44,
              child: Text('$goal', textAlign: TextAlign.center, style: context.tx.titleMedium),
            ),
            RoundIcon(Icons.add, size: 36, tooltip: 'Thêm 1', onTap: goal >= 30 ? null : () => onGoal(goal + 1)),
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                controller: unit,
                maxLength: 12,
                decoration: const InputDecoration(hintText: 'Đơn vị: ly, trang, lần', counterText: ''),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text('Mỗi lần làm bấm 1 cái, đủ $goal thì tính là xong.', style: context.tx.bodySmall),
      ],
    ],
  );
}

class IconBox extends StatelessWidget {
  const IconBox(this.icon, {super.key, this.size = 36, this.bg, this.fg});
  final IconData icon;
  final double size;
  final Color? bg;
  final Color? fg;
  @override
  Widget build(BuildContext context) {
    final t = context.tok;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: bg ?? t.cell, borderRadius: BorderRadius.circular(size * .28)),
      child: Icon(icon, size: size * .52, color: fg ?? t.ink),
    );
  }
}

/// Mặt tâm trạng 5 mức, tự vẽ.
class MoodFace extends StatelessWidget {
  const MoodFace(this.score, {super.key, this.size = 44});
  final int score;
  final double size;
  static const colors = [Color(0xFFC2453D), Color(0xFFE08A4A), Color(0xFFB8A44C), Color(0xFF5DAE6A), Color(0xFF2F8F5B)];
  @override
  Widget build(BuildContext context) => CustomPaint(size: Size.square(size), painter: _FacePainter(score));
}

class _FacePainter extends CustomPainter {
  _FacePainter(this.score);
  final int score;
  @override
  void paint(Canvas c, Size s) {
    final col = MoodFace.colors[score - 1];
    final r = s.width / 2;
    final ctr = Offset(r, r);
    c.drawCircle(ctr, r, Paint()..color = col);
    final ink = Paint()
      ..color = Colors.white
      ..strokeWidth = s.width * .07
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    c.drawCircle(Offset(r * .66, r * .8), s.width * .055, Paint()..color = Colors.white);
    c.drawCircle(Offset(r * 1.34, r * .8), s.width * .055, Paint()..color = Colors.white);
    final curve = [-.32, -.16, 0.0, .18, .34][score - 1];
    final p = Path()
      ..moveTo(r * .6, r * 1.3)
      ..quadraticBezierTo(r, r * 1.3 + curve * r * 1.4, r * 1.4, r * 1.3);
    c.drawPath(p, ink);
  }

  @override
  bool shouldRepaint(_FacePainter o) => o.score != score;
}

class ProgressRing extends StatelessWidget {
  const ProgressRing({super.key, required this.value, this.size = 52, this.stroke = 5, this.child, this.color});
  final double value;
  final double size;
  final double stroke;
  final Widget? child;
  final Color? color;
  @override
  Widget build(BuildContext context) {
    final t = context.tok;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox.expand(
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: value.clamp(0, 1)),
              duration: const Duration(milliseconds: 500),
              curve: Curves.easeOutCubic,
              builder: (_, v, _) =>
                  CircularProgressIndicator(value: v, strokeWidth: stroke, backgroundColor: t.cell, color: color ?? t.green, strokeCap: StrokeCap.round),
            ),
          ),
          ?child,
        ],
      ),
    );
  }
}

/// Khung màn hình có nút quay lại và vùng cuộn, nút chính dính đáy.
class StepScaffold extends StatelessWidget {
  const StepScaffold({super.key, required this.children, this.bottom, this.onBack, this.title, this.sub, this.actions = const [], this.padTop = 8});
  final List<Widget> children;
  final Widget? bottom;
  final VoidCallback? onBack;
  final String? title;
  final String? sub;
  final List<Widget> actions;
  final double padTop;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
              child: Row(
                children: [
                  if (onBack != null || Navigator.of(context).canPop())
                    RoundIcon(Icons.arrow_back_ios_new, filled: false, tooltip: 'Quay lại', onTap: onBack ?? () => Navigator.of(context).maybePop())
                  else
                    const SizedBox(height: 44),
                  const Spacer(),
                  ...actions,
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: EdgeInsets.fromLTRB(20, padTop, 20, 24),
                children: [
                  if (title != null) Text(title!, style: context.tx.headlineMedium),
                  if (sub != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(sub!, style: context.tx.bodyMedium?.copyWith(color: context.tok.ink2)),
                    ),
                  if (title != null) const SizedBox(height: 20),
                  ...children,
                ],
              ),
            ),
            if (bottom != null) Padding(padding: const EdgeInsets.fromLTRB(20, 4, 20, 16), child: bottom),
          ],
        ),
      ),
    );
  }
}

class InfoLine extends StatelessWidget {
  const InfoLine(this.icon, this.text, {super.key, this.color});
  final IconData icon;
  final String text;
  final Color? color;
  @override
  Widget build(BuildContext context) {
    final t = context.tok;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(icon, size: 16, color: color ?? t.ink2),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text, style: context.tx.bodySmall?.copyWith(color: color ?? t.ink2)),
          ),
        ],
      ),
    );
  }
}

class Pearl extends StatelessWidget {
  const Pearl({super.key, this.size = 18});
  final double size;
  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: const BoxDecoration(
      shape: BoxShape.circle,
      gradient: RadialGradient(center: Alignment(-.4, -.4), colors: [Colors.white, Color(0xFFD9E4EC), Color(0xFF9FB6C6)]),
    ),
  );
}
