import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/content_entry.dart';
import 'package:lelexue_english/domain/judge_complete_dialogue.dart';
import 'package:lelexue_english/domain/judge_listen_choose.dart'
    show JudgeVerdict;

/// 补全对话数据检查（WBS 9.2，英语-34）。适用星级 2、3（模板 §3）。
void main() {
  final bank = jsonDecode(
    File('assets/data/question_bank/unit1_complete_dialogue.json')
        .readAsStringSync(),
  ) as Map<String, dynamic>;
  final unit = jsonDecode(
    File('assets/data/unit1.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final kpIds = [
    for (final k in unit['knowledgePoints'] as List) (k as Map)['id'] as String,
  ];
  final qs = (bank['questions'] as List).cast<Map<String, dynamic>>();

  test('题目 id 唯一，题型为 complete_dialogue，总数不少于 20', () {
    expect(qs.map((q) => q['id']).toSet().length, qs.length);
    expect(qs.length, greaterThanOrEqualTo(20));
    for (final q in qs) {
      expect(q['itemType'], 'complete_dialogue');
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
        'options',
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

  test('题干是两方对话且含空缺，选项数符合星级，答案可判题', () {
    for (final q in qs) {
      final id = q['id'] as String;
      final stem = (q['stem'] as Map)['text'] as String;
      expect(stem, contains('A:'), reason: id);
      expect(stem, contains('B:'), reason: id);
      expect(stem, contains('____'), reason: id);
      final opts = [
        for (final o in q['options'] as List) (o as Map)['text'] as String,
      ];
      expect(opts.toSet().length, opts.length, reason: id);
      final lv = q['level'] as int;
      if (lv == 2) expect(opts.length, inInclusiveRange(3, 4), reason: id);
      if (lv == 3) expect(opts.length, 4, reason: id);
      final a = q['answer'] as Map;
      expect(a['kind'], 'choice');
      final idx = a['index'] as int;
      final j = judgeCompleteDialogue(
        answerIndex: idx,
        chosen: idx,
        optionCount: opts.length,
        level: lv,
      );
      expect(j.verdict, JudgeVerdict.correct, reason: id);
    }
  });

  test('正确答案位置不固定', () {
    expect(
      qs.map((q) => (q['answer'] as Map)['index']).toSet().length,
      greaterThan(1),
    );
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
