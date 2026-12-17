import 'volume_paths.dart';

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// CH-11-a4（语文-18）：第 1 单元句子与题目核对。
/// 人工逐题核对：每题的「语境线索」必须出现在句子里，
/// 且线索足以唯一确定答案词语；其余选项放入句中不通顺。
const _cues = <String, String>{
  // 句中选词填空
  'sf1': '春雨过后',
  'sf2': '吹起了',
  'sf3': '没有人住',
  'sf4': '暑假里',
  'sf5': '雷声',
  'sf6': '高高举起',
  'sf7': '被老师',
  // CH-63-b 按课补题
  'sf8': '往上走',
  'sf9': '生活在',
  'sf10': '大声',
  'sf11': '水果有很多种',
  // 举一反三
  'tr1': '朗读',
  'tr2': '枝干',
  'tr3': '红旗',
  'tr4': '干干净净',
  'tr5': '清清楚楚',
  'tr6': '见面',
  'tr7': '同学之间',
  'tr8': '骑车',
  'tr9': '冷得发抖',
};

/// 阅读题：答案的依据必须在短文中；干扰项关键词不得出现在短文中。
const _readingAnswerEvidence = <String, String>{
  'r1': '大树',
  'r2': '先在树下读书',
  'r3': '沙沙作响',
};
const _readingDistractorKeys = <String, List<String>>{
  'r1': ['远足', '大雨'],
  'r2': ['操场', '午睡'],
  'r3': ['掉到', '黄色'],
};

void main() {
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
      expect(ids.toSet(), _cues.keys.toSet());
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
        final cue = _cues[q['id']]!;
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
      expect(ids.toSet(), _readingAnswerEvidence.keys.toSet());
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
          passage.contains(_readingAnswerEvidence[id]!),
          isTrue,
          reason: '$id 短文缺依据',
        );
        for (final k in _readingDistractorKeys[id]!) {
          expect(passage.contains(k), isFalse, reason: '$id 干扰项「$k」在短文中');
        }
      }
    });
    test('答案选项与依据对应', () {
      final byId = {for (final q in reading) q['id'] as String: q};
      expect(answerOf(byId['r1']!), contains('树'));
      expect(answerOf(byId['r2']!), contains('读书'));
      expect(answerOf(byId['r3']!), contains('沙沙'));
    });
  });
}
