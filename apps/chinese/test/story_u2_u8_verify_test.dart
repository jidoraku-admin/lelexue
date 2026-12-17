import 'volume_paths.dart';

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// CH-50-d（语文-155）：第 2–8 单元剧情正文用字与配音稿核对。
void main() {
  final story = jsonDecode(
    File(testStoryLaterUnitsPath).readAsStringSync(),
  ) as Map<String, dynamic>;
  final lists = jsonDecode(
    File(testCharListsPath).readAsStringSync(),
  ) as Map<String, dynamic>;
  final allowed =
      (lists['shiziBiao_p109_p111'] as String) +
      (lists['xiezibiao_p112_p113'] as String);
  final units = (story['units'] as List).cast<Map<String, dynamic>>();

  test('单元编号从 2 起连续，每单元行数一致且非空（读数据，不写死单元数）', () {
    final nums = units.map((u) => u['unit'] as int).toList();
    expect(nums, isNotEmpty);
    expect(nums, [for (var i = 0; i < nums.length; i++) 2 + i]);
    final n = (units.first['lines'] as List).length;
    expect(n, greaterThan(0));
    for (final u in units) {
      expect((u['lines'] as List).length, n, reason: '第 ${u['unit']} 单元');
    }
  });

  test('正文用字属字表或豁免名单', () {
    for (final u in units) {
      var t = (u['lines'] as List).join('\n');
      for (final e in [...(u['exempt'] as List), '小芽', '{玩家}']) {
        t = t.replaceAll(e as String, '');
      }
      t = t.replaceAll(RegExp(r'[，。！？：；、“”\s]'), '');
      final bad = t.runes
          .map(String.fromCharCode)
          .where((c) => !allowed.contains(c))
          .toList();
      expect(bad, isEmpty, reason: '第 ${u['unit']} 单元');
    }
  });

  test('配音稿与正文逐行一致（占位符替换为小朋友）', () {
    for (final u in units) {
      final lines = (u['lines'] as List).cast<String>();
      final voice = (u['voice'] as List).cast<Map<String, dynamic>>();
      expect(voice.length, lines.length);
      for (var i = 0; i < lines.length; i++) {
        expect(voice[i]['text'], lines[i].replaceAll('{玩家}', '小朋友'));
      }
    }
  });
}
