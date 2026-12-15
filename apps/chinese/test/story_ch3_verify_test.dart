import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// CH-03-c3（语文-21）：第 3 章正文用字核对。
/// 核对项：
/// 1. 正文用字（去豁免名单与标点）逐字属全册识字表与写字表；
/// 2. 豁免名单逐项复核（小芽、咕咕确有字在字表外）；
/// 3. 本章生字与 chinese.md 第 4 节、unit1-chars.json 第 3 课一致，且全部在正文出现；
/// 4. 记录正文用到的他课字（属字表，符合 0039 裁-8 判据）。
const _otherLessonChars = '严兴准凉备大急爽读跟静';

void main() {
  final story = jsonDecode(
    File('../../docs/data/chinese-story-ch3.json').readAsStringSync(),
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

  test('豁免名单固定为 4 项；小芽、咕咕确有字在字表外（已复核保留）', () {
    expect(story['exempt'], ['小芽', '咕咕', '字之森', '{玩家}']);
    for (final e in ['小芽', '咕咕']) {
      final outside = e.split('').where((c) => !allowed.contains(c)).toList();
      expect(outside, isNotEmpty, reason: '$e 全部字都在字表内，无需豁免');
    }
  });

  test('本章生字与 unit1-chars.json 第 3 课一致', () {
    final lesson = (unit['lessons'] as List)[2] as Map<String, dynamic>;
    final all = (lesson['chars'] as List).cast<String>();
    expect(all.toSet(), newChars.split('').toSet());
    expect(newChars.length, 7);
    expect(newChars.split('').toSet().length, 7);
  });

  test('本章生字与 chinese.md 第 4 节第 3 章一致', () {
    final md = File('../../docs/product/chinese.md').readAsStringSync();
    final row = md.split('\n').firstWhere((l) => l.startsWith('| 第 3 章 |'));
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

  test('正文用到的他课字固定为 11 个，且都在字表内', () {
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
