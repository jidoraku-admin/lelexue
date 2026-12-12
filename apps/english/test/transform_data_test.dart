import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/content_entry.dart';
import 'package:lelexue_english/domain/judge_listen_choose.dart'
    show JudgeVerdict;
import 'package:lelexue_english/domain/judge_transform.dart';

/// 句型转换数据检查（WBS 9.2，英语-35）。适用星级 2、3（模板 §3）。
void main() {
  final bank = jsonDecode(
    File('assets/data/question_bank/unit1_transform.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final unit = jsonDecode(
    File('assets/data/unit1.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final kpIds = [
    for (final k in unit['knowledgePoints'] as List) (k as Map)['id'] as String,
  ];
  final qs = (bank['questions'] as List).cast<Map<String, dynamic>>();

  test('题目 id 唯一，题型为 transform，总数不少于 20', () {
    expect(qs.map((q) => q['id']).toSet().length, qs.length);
    expect(qs.length, greaterThanOrEqualTo(20));
    for (final q in qs) {
      expect(q['itemType'], 'transform');
    }
  });

  test('只含 2、3 星，每个知识点两个星级都有题', () {
    for (final q in qs) {
      expect([2, 3], contains(q['level']), reason: '${q['id']}');
    }
    for (final kp in kpIds) {
      final mine = qs.where((q) => (q['knowledgePoints'] as List).contains(kp));
      for (final lv in [2, 3]) {
        expect(
          mine.where((q) => q['level'] == lv),
          isNotEmpty,
          reason: '$kp $lv★',
        );
      }
    }
  });

  test('字段齐全，知识点编码合法，状态为 draft', () {
    for (final q in qs) {
      for (final f in [
        'stem',
        'answer',
        'explanation',
        'source',
        'knowledgePoints',
        'level',
        'difficulty',
      ]) {
        expect(q[f], isNotNull, reason: '${q['id']} 缺 $f');
      }
      expect((q['knowledgePoints'] as List).length, 1);
      for (final kp in q['knowledgePoints'] as List) {
        expect(kKnowledgeCodePattern.hasMatch(kp as String), isTrue);
        expect(kpIds, contains(kp));
      }
      expect((q['difficulty'] as int), inInclusiveRange(1, 5));
      expect(q['status'], 'draft');
      expect(q['validation'], 'not_checked');
    }
  });

  test('答案结构：text 可判题，sequence 的 order 与选项 id 一一对应且可判题', () {
    var texts = 0, seqs = 0;
    for (final q in qs) {
      final id = q['id'] as String;
      final lv = q['level'] as int;
      final a = q['answer'] as Map;
      if (a['kind'] == 'text') {
        texts++;
        final acc = (a['accepted'] as List).cast<String>();
        expect(acc, isNotEmpty, reason: id);
        expect(q['options'], isNull, reason: id);
        expect(
          judgeTransformText(
            accepted: acc,
            input: acc.first,
            level: lv,
          ).verdict,
          JudgeVerdict.correct,
          reason: id,
        );
      } else {
        expect(a['kind'], 'sequence', reason: id);
        seqs++;
        final order = (a['order'] as List).cast<String>();
        final optIds = [
          for (final o in q['options'] as List) (o as Map)['id'] as String,
        ];
        expect(optIds.toSet().length, optIds.length, reason: id);
        expect(order.toSet(), optIds.toSet(), reason: id);
        expect(order.length, optIds.length, reason: id);
        expect(optIds, isNot(order), reason: '$id 选项展示顺序不应等于答案顺序');
        expect(
          judgeTransformSequence(
            order: order,
            chosen: order,
            level: lv,
          ).verdict,
          JudgeVerdict.correct,
          reason: id,
        );
      }
    }
    expect(texts, greaterThan(0));
    expect(seqs, greaterThan(0));
  });

  test('解析与来源按模板填写', () {
    for (final q in qs) {
      expect(((q['explanation'] as Map)['text'] as String).trim(), isNotEmpty);
      final s = q['source'] as Map;
      expect(s['origin'], 'original');
      expect(s['reference'] as String, startsWith('人工编写，题型参考：'));
    }
  });
}
