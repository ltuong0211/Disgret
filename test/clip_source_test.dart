import 'dart:convert';

import 'package:disgret/config.dart';
import 'package:disgret/logic/clip_source.dart';
import 'package:disgret/logic/clips.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('đọc được dòng từ bảng clips trên Supabase (cột video thay cho file)', () {
    final row =
        jsonDecode('''
      {"id":"k011","video":"k011.mp4","title":"Sam Sulek gym edit","author":"TxxT","theme":"sport","sport":"gym",
       "motive":["health","prove_self"],"format":"edit","energy":"intense","need":"push","lang":"en","sec":25,
       "moment":["start"],"flags":[]}''')
            as Map<String, Object?>;
    final c = ClipItem.fromJson(row);
    expect(c.video, 'k011.mp4');
    expect(c.file, 'assets/clips/k011.mp4');
    expect(c.motive, ['health', 'prove_self']);
    expect(c.sec, 25);
  });

  test('clips.json cũ vẫn đọc được, tên file video lấy từ đường dẫn', () {
    final lib = ClipLibrary.fromJsonString(
      '{"clips":[{"id":"r1","file":"assets/clips/r1.mp4","title":"t","author":"—","theme":"study","sport":null,'
      '"motive":[],"format":"speech","energy":"warm","need":"push","lang":"en","sec":23,"moment":["start"],"flags":[]}]}',
    );
    expect(lib.clips.single.video, 'r1.mp4');
    expect(lib.byId['r1']!.file, 'assets/clips/r1.mp4');
  });

  test('mặc định trỏ vào project Supabase của nhóm, chỉ dùng khoá công khai', () {
    expect(ClipSource.instance.enabled, isTrue);
    expect(supabaseUrl, startsWith('https://'));
    expect(supabaseAnonKey, isNot(contains('secret')));
    expect(supabaseAnonKey.startsWith('sb_publishable_') || supabaseAnonKey.startsWith('eyJ'), isTrue);
  });
}
