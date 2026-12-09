// 4.2 Lịch nhiệt (heat map) tự vẽ bằng widget, màu lấy từ AppColors.heatOf(context).
import 'package:material_ui/material_ui.dart';

import '../data/habit_science.dart';
import '../theme/app_theme.dart';

/// Một ô lịch nhiệt. [level] null nghĩa là ngày chưa tới (chỉ có viền).
class HeatCell extends StatelessWidget {
  const HeatCell({required this.level, this.freeze = false, this.size, this.child, super.key});

  final int? level;
  final bool freeze;
  final double? size;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final heat = AppColors.heatOf(context);
    final level = this.level;

    final Border? border;
    if (freeze) {
      border = Border.all(color: scheme.tertiary, width: 1.5);
    } else if (level == null) {
      border = Border.all(color: scheme.outlineVariant);
    } else {
      border = null;
    }

    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: level == null ? null : heat[level],
        borderRadius: AppRadius.heatCellBorder,
        border: border,
      ),
      child: child,
    );
  }
}

/// Mức màu của một thói quen trong một ngày; null (ô chỉ có viền) nếu ngày chưa tới,
/// hoặc ngày không có trong lịch mà cũng không làm (ví dụ thói quen hằng tuần).
int? habitHeatLevel(HabitHistory history, DateTime day, DateTime today) {
  if (day.isAfter(today)) return null;
  if (!history.isScheduled(day) && !history.isDone(day)) return null;
  return HabitScience.heatLevel(history.valueOn(day));
}
