// Nút giữ: giữ đủ [duration] thì gọi [onDone]; thả tay sớm là huỷ.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../theme.dart';

class HoldButton extends StatefulWidget {
  const HoldButton({
    super.key,
    required this.onDone,
    this.duration = const Duration(seconds: 3),
    this.size = 96,
    this.icon = Icons.fingerprint,
    this.label = 'Giữ để xác nhận',
    this.onProgress,
  });
  final VoidCallback onDone;
  final Duration duration;
  final double size;
  final IconData icon;
  final String label;
  final ValueChanged<double>? onProgress;

  @override
  State<HoldButton> createState() => _HoldButtonState();
}

class _HoldButtonState extends State<HoldButton> with SingleTickerProviderStateMixin {
  late final AnimationController c = AnimationController(vsync: this, duration: widget.duration)
    ..addListener(() => widget.onProgress?.call(c.value))
    ..addStatusListener((s) {
      if (s == AnimationStatus.completed) {
        HapticFeedback.heavyImpact();
        widget.onDone();
        c.reset();
      }
    });

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  void _start() {
    HapticFeedback.lightImpact();
    c.forward();
  }

  void _cancel() {
    if (c.isAnimating) c.reverse();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tok;
    return Semantics(
      button: true,
      label: widget.label,
      onTap: widget.onDone,
      child: GestureDetector(
        onTapDown: (_) => _start(),
        onTapUp: (_) => _cancel(),
        onTapCancel: _cancel,
        child: AnimatedBuilder(
          animation: c,
          builder: (_, _) => SizedBox(
            width: widget.size + 16,
            height: widget.size + 16,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: widget.size + 14,
                  height: widget.size + 14,
                  child: CircularProgressIndicator(value: c.value, strokeWidth: 5, color: t.green, backgroundColor: t.cell, strokeCap: StrokeCap.round),
                ),
                Transform.scale(
                  scale: 1.0 - c.value * .06,
                  child: Container(
                    width: widget.size,
                    height: widget.size,
                    decoration: BoxDecoration(color: t.pri, shape: BoxShape.circle),
                    child: Icon(widget.icon, color: t.onPri, size: widget.size * .42),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
