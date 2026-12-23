import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/data/after_class_items.dart';

import 'volume_paths.dart';

/// CH-100：课后题要点（第 1–26 课）数据校验。
void main() {
  final lessons = parseAfterClassItems(
    jsonDecode(
      File('$testVolumeDir/chinese-g3a-after-class-items.json')
          .readAsStringSync(),
    ) as Map<String, dynamic>,
  );

  test('覆盖第 1–26 课，每课有要点卡', () {
    expect([
      for (final l in lessons) l.lesson,
    ], List.generate(26, (i) => i + 1));
    for (final l in lessons) {
      expect(l.cards, isNotEmpty, reason: '第 ${l.lesson} 课');
    }
  });

  test('有题的课不少于 2 题，答案在选项内，题号唯一', () {
    final ids = <String>{};
    for (final l in lessons) {
      if (l.group.items.isNotEmpty) {
        expect(l.group.items.length, greaterThanOrEqualTo(2));
      }
      for (final i in l.group.items) {
        expect(ids.add(i.id), isTrue, reason: i.id);
        expect(i.options, contains(i.answer), reason: i.id);
      }
    }
  });

  test('坏条目跳过不抛错', () {
    final r = parseAfterClassItems(<String, dynamic>{
      'lessons': [
        'bad',
        <String, dynamic>{'lesson': 1, 'unit': 1, 'cards': [], 'items': []},
      ],
    });
    expect(r.single.lesson, 1);
  });
}
