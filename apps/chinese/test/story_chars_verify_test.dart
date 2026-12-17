import 'package:lelexue_chinese/data/asset_paths.dart';

import 'volume_paths.dart';

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// CH-69-e（T3）：第 1～3 章正文用字核对，原 story_ch1～ch3_verify 三个测试
/// 合并为按章遍历的参数化测试。豁免名单、生字与课次都读 docs/data 数据，不再写死；
/// 「他课字个数」已复核基线放在 test/verify_refs/<册>/story_other_lesson_count_unit1.json。
/// 核对项：
/// 1. 正文用字（去豁免名单与标点）逐字属字表或本章补充常用字；
/// 2. 豁免名单每个名字类项确有字在字表外；
/// 3. 本章生字与 chinese.md 第 4 节、unit1-chars.json 对应课一致，且全部在正文出现；
/// 4. 补充常用字属共用名单、不与字表重复；
/// 5. 正文用到的他课字个数为已复核基线，且都在字表内（0039 裁-8 判据）。
const _placeholder = '{玩家}';

void main() {
  final names = jsonDecode(
    File('test/verify_refs/$defaultChineseVolume/story_names.json')
        .readAsStringSync(),
  ) as Map<String, dynamic>;
  final allowedExempt = (names['allowedExempt'] as List).cast<String>();
  final otherLessonCount = (jsonDecode(
    File(
      'test/verify_refs/$defaultChineseVolume/story_other_lesson_count_unit1.json',
    ).readAsStringSync(),
  ) as Map<String, dynamic>).map((k, v) => MapEntry(int.parse(k), v as int));
  final lists = jsonDecode(
    File(testCharListsPath).readAsStringSync(),
  ) as Map<String, dynamic>;
  final unit = jsonDecode(
    File(testUnit1CharsPath).readAsStringSync(),
  ) as Map<String, dynamic>;
  final tableChars =
      (lists['shiziBiao_p109_p111'] as String) +
      (lists['xiezibiao_p112_p113'] as String);
  final commonList =
      (jsonDecode(
            File('$testDocsDataDir/chinese-story-common-chars.json')
                .readAsStringSync(),
          ) as Map<String, dynamic>)['chars']
          as String;
  final md = File('../../docs/product/chinese.md').readAsStringSync();

  for (final n in otherLessonCount.keys) {
    group('第 $n 章', () {
      final story = jsonDecode(
        File('$testDocsDataDir/chinese-story-ch$n.json').readAsStringSync(),
      ) as Map<String, dynamic>;
      final common = story['commonChars'] as String;
      final allowed = tableChars + common;
      final newChars = story['newChars'] as String;
      final exempt = (story['exempt'] as List).cast<String>();

      Set<String> bodyChars() {
        var t = (story['lines'] as List).join('\n');
        for (final e in exempt) {
          t = t.replaceAll(e, '');
        }
        t = t.replaceAll(RegExp(r'[，。！？：；、“”\s]'), '');
        return t.runes.map(String.fromCharCode).toSet();
      }

      test('正文每个字都属字表', () {
        expect(bodyChars().where((c) => !allowed.contains(c)), isEmpty);
      });

      test('豁免名单含占位符，且每个名字类项确有字在字表外', () {
        expect(exempt, contains(_placeholder));
        for (final e in exempt) {
          if (e == _placeholder || allowedExempt.contains(e)) continue;
          final outside = e.split('').where((c) => !allowed.contains(c));
          expect(outside, isNotEmpty, reason: '$e 全部字都在字表内，无需豁免');
        }
      });

      test('本章生字与 unit1-chars.json 对应课（识字+字格去重）一致', () {
        final lesson = (unit['lessons'] as List)[n - 1] as Map<String, dynamic>;
        final all = <String>{
          ...(lesson['chars'] as List).cast<String>(),
          ...((lesson['gridChars'] as List?) ?? const []).cast<String>(),
        };
        expect(all, newChars.split('').toSet());
        expect(newChars.split('').toSet().length, newChars.length);
      });

      test('本章生字与 chinese.md 第 4 节本章一致', () {
        final row = md
            .split('\n')
            .firstWhere((l) => l.startsWith('| 第 $n 章 |'));
        final cell = row.split('|')[3].replaceAll(RegExp(r'[\s;；]|字格'), '');
        expect(cell.split('').toSet(), newChars.split('').toSet());
      });

      test('本章生字全部在正文出现', () {
        final body = bodyChars();
        expect(newChars.split('').where((c) => !body.contains(c)), isEmpty);
      });

      test('补充常用字属于共用名单，且不与字表重复', () {
        expect(common.split('').every(commonList.contains), isTrue);
        expect(common.split('').where(tableChars.contains), isEmpty);
      });

      test('正文用到的他课字个数为已复核基线，且都在字表内', () {
        final other = bodyChars()
            .where((c) => !newChars.contains(c) && !common.contains(c))
            .toList();
        expect(other.length, otherLessonCount[n]);
        expect(other.every(tableChars.contains), isTrue);
      });
    });
  }
}
