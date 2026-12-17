import 'package:lelexue_chinese/data/asset_paths.dart';

import 'volume_paths.dart';

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared/question/question_validator.dart';

/// CH-11-b5（语文-28）：句中选词题按题目契约 v1 录入，
/// 与 chinese-unit1.json 的 stepSentenceFill 逐题对照（句子、选项、答案、课次不变）。
const _registry = <String, String>{'chinese.fill_word': 'choice'};

void main() {
  final items =
      ((jsonDecode(
                File(
                  '$testDocsDataDir/chinese-$defaultChineseVolume-unit1-sentence-fill-items.json',
                ).readAsStringSync(),
              ) as Map<String, dynamic>)['items']
              as List)
          .cast<Map<String, dynamic>>();
  final src = jsonDecode(
    File('$testVolumeDir/chinese-unit1.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final qs = ((src['stepSentenceFill'] as Map)['questions'] as List)
      .cast<Map<String, dynamic>>();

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

  test('与源数据逐题一致：句子、选项、答案、课次', () {
    expect(items.length, qs.length);
    for (var i = 0; i < qs.length; i++) {
      final q = items[i];
      final s = qs[i];
      final id = q['id'] as String;
      expect((q['stem'] as Map)['text'], s['sentence'], reason: id);
      expect(
        [for (final o in q['options'] as List) (o as Map)['text']],
        s['options'],
        reason: id,
      );
      expect((q['answer'] as Map)['index'], s['answerIndex'], reason: id);
      expect((q['params'] as Map)['lesson'], s['lesson'], reason: id);
    }
  });

  test('句中含空缺标记，解析点名答案词且为原创（0003、0016）', () {
    for (final q in items) {
      final id = q['id'] as String;
      expect((q['stem'] as Map)['text'], contains('___'), reason: id);
      final opts = [for (final o in q['options'] as List) (o as Map)['text']];
      final ans = opts[(q['answer'] as Map)['index'] as int];
      expect((q['explanation'] as Map)['text'], contains(ans), reason: id);
      expect((q['source'] as Map)['origin'], 'original', reason: id);
    }
  });
}
