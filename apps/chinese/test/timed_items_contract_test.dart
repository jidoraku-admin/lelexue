import 'package:lelexue_chinese/data/asset_paths.dart';

import 'volume_paths.dart';

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared/question/question_validator.dart';

/// CH-11-b4（语文-27）：限时选择题按题目契约 v1 录入。
/// 限时由玩法层控制，不入契约；偏旁与课次与 chinese-unit1.json 的 stepC_falling 逐项对照。
const _registry = <String, String>{'chinese.timed_choice': 'choice'};

void main() {
  final items =
      ((jsonDecode(
                File(
                  '$testDocsDataDir/chinese-$defaultChineseVolume-unit1-timed-items.json',
                ).readAsStringSync(),
              ) as Map<String, dynamic>)['items']
              as List)
          .cast<Map<String, dynamic>>();
  final src = jsonDecode(
    File('$testVolumeDir/chinese-unit1.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final falling = src['stepC_falling'] as Map<String, dynamic>;
  final all = [
    ...(falling['targets'] as List),
    ...(falling['distractors'] as List),
  ].cast<Map<String, dynamic>>();
  final known = <String, ({String radical, int lesson})>{
    for (final c in all)
      c['char'] as String: (
        radical: c['radical'] as String,
        lesson: c['lesson'] as int,
      ),
  };
  final targets = [
    for (final t in (falling['targets'] as List).cast<Map>())
      t['char'] as String,
  ];

  String answerOf(Map<String, dynamic> q) {
    final opts = q['options'] as List;
    return (opts[(q['answer'] as Map)['index'] as int] as Map)['text']
        as String;
  }

  test('每道题通过契约 v1 校验（V1–V10），状态为 draft，id 与知识点唯一', () {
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
    final kps = items.expand((q) => q['knowledgePoints'] as List).toList();
    expect(kps.toSet().length, kps.length);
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

  test('覆盖 stepC_falling 全部目标字，解析非空且为原创（0003、0016）', () {
    expect(items.map(answerOf).toList(), targets);
    for (final q in items) {
      expect((q['explanation'] as Map)['text'], isNotEmpty);
      expect((q['source'] as Map)['origin'], 'original');
    }
  });
}
