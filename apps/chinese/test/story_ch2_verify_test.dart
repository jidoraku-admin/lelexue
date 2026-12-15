import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// CH-03-c2（语文-20）：第 2 章正文用字核对。
/// 核对项：
/// 1. 正文用字（去豁免名单与标点）逐字属全册识字表与写字表；
/// 2. 豁免名单逐项复核（含本章新增的「花园」）；
/// 3. 本章生字（识字 7 + 字格 7，去重）与 chinese.md 第 4 节、unit1-chars.json 第 2 课一致，且全部在正文出现；
/// 4. 记录正文用到的他课字（属字表，符合 0039 裁-8 判据）。
const _otherLessonChars = '乱停凉刮大懒抖爽相';

void main() {
  final story = jsonDecode(
    File('../../docs/data/chinese-story-ch2.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final lists = jsonDecode(
    File('../../docs/data/chinese-g3a-char-lists.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final unit = jsonDecode(
    File('../../docs/data/chinese-g3a-unit1-chars.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final tableChars =
      (lists['shiziBiao_p109_p111'] as String) +
      (lists['xiezibiao_p112_p113'] as String);
  final commonList =
      (jsonDecode(
            File('../../docs/data/chinese-story-common-chars.json')
                .readAsStringSync(),
          ) as Map<String, dynamic>)['chars']
          as String;
  final common = story['commonChars'] as String;
  // 正文可用字：字表 + 本章补充常用字（决定 0080）。
  final allowed = tableChars + common;
  final newChars = story['newChars'] as String;

  Set<String> bodyChars() {
    var t = (story['lines'] as List).join('\n');
    for (final e in (story['exempt'] as List)) {
      t = t.replaceAll(e as String, '');
    }
    t = t.replaceAll(RegExp(r'[，。！？：；、“”\s]'), '');
    return t.runes.map(String.fromCharCode).toSet();
  }

  test('补充常用字属于共用名单，且不与字表重复', () {
    expect(common.split('').every(commonList.contains), isTrue);
    expect(common.split('').where(tableChars.contains), isEmpty);
  });

  test('正文每个字都属字表', () {
    final out = bodyChars().where((c) => !allowed.contains(c)).toList();
    expect(out, isEmpty);
  });

  test('豁免名单固定为 5 项，且每项确有字在字表外（已复核保留）', () {
    expect(story['exempt'], ['小芽', '花花姐', '字之森', '花园', '{玩家}']);
    for (final e in ['小芽', '花花姐', '字之森', '花园']) {
      final outside = e.split('').where((c) => !allowed.contains(c)).toList();
      expect(outside, isNotEmpty, reason: '$e 全部字都在字表内，无需豁免');
    }
  });

  test('本章生字与 unit1-chars.json 第 2 课（识字+字格去重）一致', () {
    final lesson = (unit['lessons'] as List)[1] as Map<String, dynamic>;
    final all = <String>[
      ...(lesson['chars'] as List).cast<String>(),
      ...(lesson['gridChars'] as List).cast<String>(),
    ];
    expect(all.toSet(), newChars.split('').toSet());
    expect(newChars.length, 14);
    expect(newChars.split('').toSet().length, 14);
  });

  test('本章生字与 chinese.md 第 4 节第 2 章一致', () {
    final md = File('../../docs/product/chinese.md').readAsStringSync();
    final row = md.split('\n').firstWhere((l) => l.startsWith('| 第 2 章 |'));
    final cell = row.split('|')[3].replaceAll(RegExp(r'[\s;；]|字格'), '');
    expect(cell.split('').toSet(), newChars.split('').toSet());
  });

  test('本章生字全部在正文出现', () {
    final body = bodyChars();
    expect(
      newChars.split('').where((c) => !body.contains(c)).toList(),
      isEmpty,
    );
  });

  test('正文用到的他课字固定为 9 个，且都在字表内', () {
    final other =
        bodyChars()
            .where((c) => !newChars.contains(c) && !common.contains(c))
            .toList()
          ..sort();
    final expected = _otherLessonChars.split('')..sort();
    expect(other, expected);
    expect(other.every(tableChars.contains), isTrue);
  });
}
