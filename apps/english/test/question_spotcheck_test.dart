import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/content_entry.dart';

/// 五类题型单元内抽检（WBS 23.2，EN-T-107）。
/// 跨题型汇总：id 全局唯一、题型与文件一致、知识点合法、
/// 每类题型对每个知识点都有题、必备字段齐全、答案与选项自洽。
void main() {
  const types = [
    'choose',
    'listen_choose',
    'complete_dialogue',
    'transform',
    'judge_passage',
  ];
  Map<String, dynamic> load(String path) =>
      jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;

  final unit = load('assets/data/unit1.json');
  final kpIds = {
    for (final k in unit['knowledgePoints'] as List) (k as Map)['id'] as String,
  };
  final banks = {
    for (final t in types)
      t: (load('assets/data/question_bank/unit1_$t.json')['questions'] as List)
          .cast<Map<String, dynamic>>(),
  };

  test('五类题型文件都有题', () {
    for (final t in types) {
      expect(banks[t], isNotEmpty, reason: t);
    }
  });

  test('题目 id 跨五类全局唯一', () {
    final ids = [
      for (final qs in banks.values)
        for (final q in qs) q['id'] as String,
    ];
    expect(ids.toSet().length, ids.length);
  });

  test('itemType 与文件一致，状态与校验字段存在', () {
    for (final e in banks.entries) {
      for (final q in e.value) {
        expect(q['itemType'], e.key, reason: '${q['id']}');
        expect(q['status'], isNotNull, reason: '${q['id']} status');
        expect(q['validation'], isNotNull, reason: '${q['id']} validation');
        expect(q['source'], isNotNull, reason: '${q['id']} source');
        expect(q['explanation'], isNotNull, reason: '${q['id']} explanation');
      }
    }
  });

  test('知识点编码合法且属于 Unit 1', () {
    for (final e in banks.entries) {
      for (final q in e.value) {
        final kps = (q['knowledgePoints'] as List).cast<String>();
        expect(kps, isNotEmpty, reason: '${q['id']}');
        for (final kp in kps) {
          expect(kKnowledgeCodePattern.hasMatch(kp), isTrue, reason: kp);
          expect(kpIds, contains(kp), reason: '${q['id']}');
        }
      }
    }
  });

  test('每类题型覆盖每个知识点', () {
    for (final e in banks.entries) {
      final covered = {
        for (final q in e.value)
          ...(q['knowledgePoints'] as List).cast<String>(),
      };
      expect(
        covered.containsAll(kpIds),
        isTrue,
        reason: '${e.key} 缺 ${kpIds.difference(covered)}',
      );
    }
  });

  test('星级与难度取值合法', () {
    for (final e in banks.entries) {
      for (final q in e.value) {
        expect([1, 2, 3], contains(q['level']), reason: '${q['id']}');
        expect(
          q['difficulty'] as int,
          inInclusiveRange(1, 5),
          reason: '${q['id']}',
        );
      }
    }
  });

  test('选择类题目答案下标落在选项范围内', () {
    for (final t in ['choose', 'listen_choose']) {
      for (final q in banks[t]!) {
        final options = q['options'] as List;
        final a = q['answer'] as Map<String, dynamic>;
        expect(a['kind'], 'choice', reason: '${q['id']}');
        expect(
          a['index'] as int,
          inInclusiveRange(0, options.length - 1),
          reason: '${q['id']}',
        );
        expect(
          options.toSet().length,
          options.length,
          reason: '${q['id']} 选项重复',
        );
      }
    }
  });
}
