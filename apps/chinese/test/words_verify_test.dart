import 'package:lelexue_chinese/data/asset_paths.dart';

import 'volume_paths.dart';

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// CH-11-a3（语文-17）：第 1 单元词语逐条核对。
/// 参照表为人工逐条核对结果：题目 id -> 正确答案词语。
/// 参照表放在 test/verify_refs/<册>/words_unit1.json，随册编码取用，不写进 Dart。

void main() {
  final ref = jsonDecode(
    File('test/verify_refs/$defaultChineseVolume/words_unit1.json')
        .readAsStringSync(),
  ) as Map<String, dynamic>;
  final fillAnswers = (ref['fill'] as Map).cast<String, String>();
  final transferAnswers = (ref['transfer'] as Map).cast<String, String>();
  final distractors = (ref['distractors'] as List).cast<String>();
  final data = jsonDecode(
    File('$testVolumeDir/chinese-unit1.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final fill = ((data['stepSentenceFill'] as Map)['questions'] as List)
      .cast<Map>();
  final transfer = ((data['stepTransfer'] as Map)['questions'] as List)
      .cast<Map>();
  final chars = jsonDecode(
    File(testUnit1CharsPath).readAsStringSync(),
  ) as Map<String, dynamic>;
  final lessonChars = <int, Set<String>>{
    for (final l in (chars['lessons'] as List).cast<Map>())
      l['lesson'] as int: {
        ...(l['chars'] as List).cast<String>(),
        ...((l['gridChars'] as List?) ?? const []).cast<String>(),
      },
  };

  // CH-105：词语表词（按课）作答案时不要求含生字。
  final wordListByLesson = {
    for (final e
        in ((jsonDecode(
                  File(
                    '$testDocsDataDir/chinese-$defaultChineseVolume-word-list.json',
                  ).readAsStringSync(),
                ) as Map<String, dynamic>)['lessons']
                as Map<String, dynamic>)
            .entries)
      int.parse(e.key): (e.value as List).cast<String>().toSet(),
  };

  String answerOf(Map q) =>
      (q['options'] as List)[q['answerIndex'] as int] as String;

  void checkGroup(String name, List<Map> qs, Map<String, String> expected) {
    test('$name：题目集合与核对表一致', () {
      expect(qs.map((q) => q['id']).toSet(), expected.keys.toSet());
    });
    test('$name：答案词语与核对表一致', () {
      for (final q in qs) {
        expect(answerOf(q), expected[q['id']], reason: '${q['id']} 答案不符');
      }
    });
    test('$name：每题恰有一个空、选项互不相同且均为已核对词语', () {
      for (final q in qs) {
        expect(
          '___'.allMatches(q['sentence'] as String).length,
          1,
          reason: '${q['id']} 空位数不为 1',
        );
        final opts = (q['options'] as List).cast<String>();
        expect(opts.toSet().length, opts.length, reason: '${q['id']} 选项重复');
        for (final o in opts) {
          expect(
            {...expected.values, ...distractors},
            contains(o),
            reason: '${q['id']} 选项「$o」未经核对',
          );
        }
      }
    });
    test('$name：答案词语含所标课次的生字', () {
      for (final q in qs) {
        final w = answerOf(q);
        final set = lessonChars[q['lesson']]!;
        expect(
          w.split('').any(set.contains) ||
              (wordListByLesson[q['lesson']]?.contains(w) ?? false),
          isTrue,
          reason: '${q['id']} 「$w」不含第 ${q['lesson']} 课生字',
        );
      }
    });
    test('$name：答案词语不出现在句子里（避免泄题）', () {
      for (final q in qs) {
        expect((q['sentence'] as String).contains(answerOf(q)), isFalse);
      }
    });
  }

  checkGroup('句中选词填空', fill, fillAnswers);
  checkGroup('举一反三', transfer, transferAnswers);
}
