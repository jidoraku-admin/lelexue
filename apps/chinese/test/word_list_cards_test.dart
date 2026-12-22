import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'volume_paths.dart';

// CH-95：教材词语表 250 词逐课进学页词语卡。

void main() {
  final plan = jsonDecode(
    File('$testDocsDataDir/chinese-g3a-word-list.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final words = (plan['lessons'] as Map).cast<String, dynamic>();

  test('词语表 250 词，略读课与古诗课无词语', () {
    final all = [
      for (final v in words.values) ...(v as List).cast<String>(),
    ];
    expect(all.length, 250);
    for (final k in ['3', '4', '7', '9', '10', '13', '19', '20', '23', '26']) {
      expect(words.containsKey(k), isFalse, reason: '第 $k 课');
    }
  });

  test('每课词语卡屏含本课词语表全部词语', () {
    final shown = <int, String>{};
    for (var u = 1; u <= 8; u++) {
      final learn = jsonDecode(
        File('$testVolumeDir/chinese-learn-unit$u.json').readAsStringSync(),
      ) as Map<String, dynamic>;
      for (final l in (learn['lessons'] as List).cast<Map<String, dynamic>>()) {
        shown[l['lesson'] as int] = [
          for (final s in (l['screens'] as List).cast<Map<String, dynamic>>())
            if (s['type'] == 'word') s['text'] as String,
        ].join();
      }
    }
    for (final e in words.entries) {
      for (final w in (e.value as List).cast<String>()) {
        expect(shown[int.parse(e.key)], contains(w), reason: '第 ${e.key} 课 $w');
      }
    }
  });
}
