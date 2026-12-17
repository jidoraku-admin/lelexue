import 'package:lelexue_chinese/data/asset_paths.dart';

import 'volume_paths.dart';

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared/question/question_validator.dart';

/// CH-11-b2（语文-25）：偏旁选字题按题目契约 v1 录入。
/// 契约校验用共通校验器；偏旁与课次与 chinese-unit1.json 逐项对照。
const _registry = <String, String>{'chinese.pick_by_radical': 'choice'};

void main() {
  final items =
      ((jsonDecode(
                File(
                  '$testDocsDataDir/chinese-$defaultChineseVolume-unit1-radical-items.json',
                ).readAsStringSync(),
              ) as Map<String, dynamic>)['items']
              as List)
          .cast<Map<String, dynamic>>();
  final src = jsonDecode(
    File('$testVolumeDir/chinese-unit1.json').readAsStringSync(),
  ) as Map<String, dynamic>;

  // 字 -> (偏旁, 课次)，来自 stepB_cardplay 与 stepC_falling。
  final known = <String, ({String radical, int lesson})>{};
  void collect(List l) {
    for (final c in l.cast<Map<String, dynamic>>()) {
      known[c['char'] as String] = (
        radical: c['radical'] as String,
        lesson: c['lesson'] as int,
      );
    }
  }

  final b = src['stepB_cardplay'] as Map<String, dynamic>;
  collect([b['start'], ...(b['hand'] as List)]);
  final c = src['stepC_falling'] as Map<String, dynamic>;
  collect([...(c['targets'] as List), ...(c['distractors'] as List)]);

  String answerOf(Map<String, dynamic> q) {
    final opts = q['options'] as List;
    return (opts[(q['answer'] as Map)['index'] as int] as Map)['text']
        as String;
  }

  test('每道题通过契约 v1 校验（V1–V10），状态为 draft，id 唯一', () {
    expect(items, isNotEmpty);
    for (final q in items) {
      expect(
        validateQuestion(q, registry: _registry),
        isEmpty,
        reason: q['id'] as String,
      );
      expect(q['status'], 'draft');
    }
    expect(items.map((q) => q['id']).toSet().length, items.length);
  });

  test('答案字的偏旁与课次和源数据一致，且每题只有一个选项带题干偏旁', () {
    for (final q in items) {
      final id = q['id'] as String;
      final params = q['params'] as Map<String, dynamic>;
      final opts = [
        for (final o in q['options'] as List) (o as Map)['text'] as String,
      ];
      final radical = params['radical'] as String;
      final ans = answerOf(q);
      expect(known[ans]?.radical, radical, reason: id);
      expect(known[ans]?.lesson, params['lesson'], reason: id);
      expect(opts.every(known.containsKey), isTrue, reason: id);
      expect(
        opts.where((o) => known[o]!.radical == radical).length,
        1,
        reason: id,
      );
      expect((q['stem'] as Map)['text'], contains(radical), reason: id);
    }
  });

  test('覆盖 cardplay 中的全部字（无遗漏），解析非空且为原创（0003、0016）', () {
    final cards = [
      b['start'],
      ...(b['hand'] as List),
    ].map((e) => (e as Map)['char']).toSet();
    expect(items.map(answerOf).toSet(), cards);
    for (final q in items) {
      expect((q['explanation'] as Map)['text'], isNotEmpty);
      expect((q['source'] as Map)['origin'], 'original');
    }
  });
}
