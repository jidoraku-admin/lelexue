import 'package:lelexue_chinese/data/asset_paths.dart';

import 'volume_paths.dart';

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared/question/question_validator.dart';

/// CH-11-b6（语文-29）：举一反三与阅读选择题按题目契约 v1 录入，
/// 与 chinese-unit1.json 的 stepTransfer、stepD_reading 逐题对照（题干、选项、答案不变）。
const _registry = <String, String>{'chinese.reading_choice': 'choice'};

void main() {
  final items =
      ((jsonDecode(
                File(
                  '$testDocsDataDir/chinese-$defaultChineseVolume-unit1-transfer-reading-items.json',
                ).readAsStringSync(),
              ) as Map<String, dynamic>)['items']
              as List)
          .cast<Map<String, dynamic>>();
  final src = jsonDecode(
    File('$testVolumeDir/chinese-unit1.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final transfer = ((src['stepTransfer'] as Map)['questions'] as List)
      .cast<Map<String, dynamic>>();
  final reading = src['stepD_reading'] as Map<String, dynamic>;
  final rq = (reading['questions'] as List).cast<Map<String, dynamic>>();

  test('每道题通过契约 v1 校验（V1–V10），状态为 draft，id 与知识点唯一', () {
    expect(items.length, transfer.length + rq.length);
    for (final q in items) {
      expect(
        validateQuestion(q, registry: _registry),
        isEmpty,
        reason: q['id'] as String,
      );
      expect(q['status'], 'draft');
      expect((q['source'] as Map)['origin'], 'original');
    }
    expect(items.map((q) => q['id']).toSet().length, items.length);
    final kps = items.expand((q) => q['knowledgePoints'] as List).toList();
    expect(kps.toSet().length, kps.length);
  });

  test('举一反三与源数据逐题一致：句子、选项、答案、课次', () {
    for (var i = 0; i < transfer.length; i++) {
      final q = items[i];
      final s = transfer[i];
      final id = q['id'] as String;
      expect((q['stem'] as Map)['text'], s['sentence'], reason: id);
      expect(
        [for (final o in q['options'] as List) (o as Map)['text']],
        s['options'],
        reason: id,
      );
      expect((q['answer'] as Map)['index'], s['answerIndex'], reason: id);
      expect((q['params'] as Map)['lesson'], s['lesson'], reason: id);
      expect((q['stem'] as Map)['text'], contains('___'), reason: id);
    }
  });

  test('阅读题与源数据逐题一致，短文随题放 params.passage', () {
    for (var i = 0; i < rq.length; i++) {
      final q = items[transfer.length + i];
      final s = rq[i];
      final id = q['id'] as String;
      expect((q['stem'] as Map)['text'], s['question'], reason: id);
      expect(
        [for (final o in q['options'] as List) (o as Map)['text']],
        s['options'],
        reason: id,
      );
      expect((q['answer'] as Map)['index'], s['answerIndex'], reason: id);
      expect((q['params'] as Map)['passage'], reading['passage'], reason: id);
    }
  });
}
