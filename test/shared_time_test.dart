// Dữ liệu ghi trên web (giờ UTC có chữ Z) phải rơi đúng ngày trên app, dù máy ở múi giờ nào.
import 'package:disgret/data/day.dart';
import 'package:disgret/data/models.dart';
import 'package:disgret/data/options.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('giờ UTC được đổi sang giờ máy', () {
    final local = DateTime(2026, 12, 16, 4, 30); // 04:30 sáng giờ máy
    final iso = local.toUtc().toIso8601String();
    final t = Task.fromJson({'id': 'a', 'title': 'x', 'dueKey': '2026-12-16', 'doneAt': iso});
    expect(t.doneAt!.isUtc, isFalse);
    expect(t.doneAt, local);
    expect(keyOf(dayOf(t.doneAt!)), '2026-12-16');
    final f = FocusLog.fromJson({'start': iso, 'planned': 25, 'done': 25});
    expect(f.start, local);
  });

  test('biểu tượng đổi qua lại giữa mã số của app và tên của web', () {
    for (final e in habitIconNames.entries) {
      expect(iconName(e.value.codePoint.toString()), e.key);
      expect(iconCode(e.key), e.value.codePoint.toString());
    }
    expect(iconName(Icons.crop_portrait.codePoint.toString()), 'book');
    expect(iconName(Icons.extension_outlined.codePoint.toString()), 'skill');
    expect(iconName(Icons.bed_outlined.codePoint.toString()), 'bed');
    expect(iconName('check'), 'check');
    expect(iconName('999'), 'check');
    expect(iconCode('khong-co'), iconCode('check'));
  });
}
