import 'volume_paths.dart';

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// CH-11-a3（语文-17）：第 1 单元词语逐条核对。
/// 参照表为人工逐条核对结果：题目 id -> 正确答案词语。
/// 句中选词填空（第 2 课）：
const _fillAnswers = <String, String>{
  'sf1': '湿润',
  'sf2': '笛子',
  'sf3': '荒凉',
  'sf4': '假期',
  'sf5': '轰隆',
  'sf6': '手臂',
  'sf7': '罚站',
  // CH-63-b 按课补题
  'sf8': '山坡',
  'sf9': '地球',
  'sf10': '朗诵',
  'sf11': '例如',
};

/// 举一反三（第 1、3 课）：
const _transferAnswers = <String, String>{
  'tr1': '热闹',
  'tr2': '粗壮',
  'tr3': '飘扬',
  'tr4': '清洁',
  'tr5': '详细',
  'tr6': '招呼',
  // CH-63-b 按课补题
  'tr7': '互相',
  'tr8': '碰撞',
  'tr9': '挨着',
};

/// 干扰项词语（人工核对：均为规范词语，且放入对应句子不通顺）。
const _distractors = <String>{
  '荒凉', '轰隆', '湿润', '假期', '罚站', '笛子', //
  '糊涂', '诵读', '厉害', '例如', '热闹', '粗壮', '详细', '手臂',
};

void main() {
  final data = jsonDecode(
    File('$testVolumeDir/chinese-unit1.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final fill = ((data['stepSentenceFill'] as Map)['questions'] as List)
      .cast<Map>();
  final transfer = ((data['stepTransfer'] as Map)['questions'] as List)
      .cast<Map>();
  final chars = jsonDecode(
    File('../../docs/data/chinese-g3a-unit1-chars.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final lessonChars = <int, Set<String>>{
    for (final l in (chars['lessons'] as List).cast<Map>())
      l['lesson'] as int: {
        ...(l['chars'] as List).cast<String>(),
        ...((l['gridChars'] as List?) ?? const []).cast<String>(),
      },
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
            {...expected.values, ..._distractors},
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
          w.split('').any(set.contains),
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

  checkGroup('句中选词填空', fill, _fillAnswers);
  checkGroup('举一反三', transfer, _transferAnswers);
}
