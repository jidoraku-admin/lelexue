import 'package:lelexue_chinese/data/asset_paths.dart';

import 'volume_paths.dart';

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// CH-11-a4（语文-18）：第 1 单元句子与题目核对。
/// 人工逐题核对：每题的「语境线索」必须出现在句子里，
/// 且线索足以唯一确定答案词语；其余选项放入句中不通顺。
/// 核对表放在 test/verify_refs/<册>/sentences_unit1.json，随册编码取用。
void main() {
  final ref = jsonDecode(
    File('test/verify_refs/$defaultChineseVolume/sentences_unit1.json')
        .readAsStringSync(),
  ) as Map<String, dynamic>;
  final cues = (ref['cues'] as Map).cast<String, String>();
  final readingAnswerEvidence = (ref['readingAnswerEvidence'] as Map)
      .cast<String, String>();
  final readingAnswerContains = (ref['readingAnswerContains'] as Map)
      .cast<String, String>();
  final readingDistractorKeys = {
    for (final e in (ref['readingDistractorKeys'] as Map).entries)
      e.key as String: (e.value as List).cast<String>(),
  };
  final data = jsonDecode(
    File('$testVolumeDir/chinese-unit1.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  List<Map> qs(String k) => ((data[k] as Map)['questions'] as List).cast<Map>();
  final blanks = [...qs('stepSentenceFill'), ...qs('stepTransfer')];
  final reading = qs('stepD_reading');
  final passage = (data['stepD_reading'] as Map)['passage'] as String;

  String answerOf(Map q) =>
      (q['options'] as List)[q['answerIndex'] as int] as String;

  group('句中选词与举一反三：句子', () {
    test('题目集合与核对表一致（20 题），id 不重复', () {
      final ids = blanks.map((q) => q['id']).toList();
      expect(ids.toSet().length, ids.length);
      expect(ids.toSet(), cues.keys.toSet());
    });
    test('每句以句号结尾、只有一个空且空不在句首', () {
      for (final q in blanks) {
        final s = q['sentence'] as String;
        expect(s.endsWith('。'), isTrue, reason: '${q['id']} 缺句号');
        expect('___'.allMatches(s).length, 1, reason: '${q['id']} 空位数');
        expect(s.startsWith('___'), isFalse, reason: '${q['id']} 空在句首');
      }
    });
    test('语境线索出现在句中，且线索不含答案词语', () {
      for (final q in blanks) {
        final cue = cues[q['id']]!;
        expect(
          (q['sentence'] as String).contains(cue),
          isTrue,
          reason: '${q['id']} 缺线索「$cue」',
        );
        expect(cue.contains(answerOf(q)), isFalse, reason: '${q['id']} 线索泄题');
      }
    });
    test('每题 3 个选项，answerIndex 在范围内，干扰项不在句中', () {
      for (final q in blanks) {
        final opts = (q['options'] as List).cast<String>();
        expect(opts.length, 3, reason: '${q['id']} 选项数');
        expect(q['answerIndex'] as int, inInclusiveRange(0, 2));
        for (final o in opts) {
          expect(
            (q['sentence'] as String).contains(o),
            isFalse,
            reason: '${q['id']} 选项「$o」已在句中',
          );
        }
      }
    });
  });

  group('阅读选择题：题目', () {
    test('题目集合与核对表一致（3 题），id 不重复', () {
      final ids = reading.map((q) => q['id']).toList();
      expect(ids.toSet().length, ids.length);
      expect(ids.toSet(), readingAnswerEvidence.keys.toSet());
    });
    test('每题 3 个选项、互不相同、answerIndex 在范围内，问句以？结尾', () {
      for (final q in reading) {
        final opts = (q['options'] as List).cast<String>();
        expect(opts.length, 3, reason: '${q['id']} 选项数');
        expect(opts.toSet().length, 3, reason: '${q['id']} 选项重复');
        expect(q['answerIndex'] as int, inInclusiveRange(0, 2));
        expect((q['question'] as String).endsWith('？'), isTrue);
      }
    });
    test('答案有短文依据，干扰项关键词不在短文中', () {
      for (final q in reading) {
        final id = q['id'] as String;
        expect(
          passage.contains(readingAnswerEvidence[id]!),
          isTrue,
          reason: '$id 短文缺依据',
        );
        for (final k in readingDistractorKeys[id]!) {
          expect(passage.contains(k), isFalse, reason: '$id 干扰项「$k」在短文中');
        }
      }
    });
    test('答案选项与依据对应', () {
      final byId = {for (final q in reading) q['id'] as String: q};
      for (final e in readingAnswerContains.entries) {
        expect(answerOf(byId[e.key]!), contains(e.value), reason: e.key);
      }
    });
  });
}
