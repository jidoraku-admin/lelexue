import 'package:lelexue_chinese/data/asset_paths.dart';

import 'volume_paths.dart';

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared/question/question_validator.dart';

/// CH-11-b1（语文-24）：字与拼音配对题按题目契约 v1 录入。
/// 契约校验用共通校验器；内容与 chinese-unit1.json 的 stepA_match 逐项对照。
const _registry = <String, String>{'chinese.match_char_pinyin': 'pairs'};

void main() {
  final items =
      ((jsonDecode(
                File(
                  '$testDocsDataDir/chinese-$defaultChineseVolume-unit1-match-items.json',
                ).readAsStringSync(),
              ) as Map<String, dynamic>)['items']
              as List)
          .cast<Map<String, dynamic>>();
  final source =
      ((jsonDecode(File('$testVolumeDir/chinese-unit1.json').readAsStringSync())
                  as Map<String, dynamic>)['stepA_match']
              as Map<String, dynamic>)['pairs']
          as List;

  test('每道题通过契约 v1 校验（V1–V10），状态为 draft', () {
    expect(items, isNotEmpty);
    for (final q in items) {
      expect(
        validateQuestion(q, registry: _registry),
        isEmpty,
        reason: q['id'] as String,
      );
      expect(q['status'], 'draft');
    }
  });

  test('id 与知识点编码唯一', () {
    expect(items.map((q) => q['id']).toSet().length, items.length);
    final kps = items.expand((q) => (q['knowledgePoints'] as List)).toList();
    expect(kps.toSet().length, kps.length);
  });

  test('配对内容与 stepA_match 完全一致（字、拼音、课次、id），无遗漏无多出', () {
    final fromItems = <String, ({String pinyin, int lesson, String id})>{};
    for (final q in items) {
      final params = q['params'] as Map<String, dynamic>;
      final pairs = ((q['answer'] as Map)['pairs'] as List).cast<List>();
      final ids = (params['pairIds'] as List).cast<String>();
      expect(ids.length, pairs.length, reason: q['id'] as String);
      for (var i = 0; i < pairs.length; i++) {
        fromItems[pairs[i][0] as String] = (
          pinyin: pairs[i][1] as String,
          lesson: params['lesson'] as int,
          id: ids[i],
        );
      }
    }
    final fromSource = {
      for (final p in source.cast<Map<String, dynamic>>())
        p['char'] as String: (
          pinyin: p['pinyin'] as String,
          lesson: p['lesson'] as int,
          id: p['id'] as String,
        ),
    };
    expect(fromItems, fromSource);
  });

  test('题干与解析不含课文原文标记，解析非空（0003、0016）', () {
    for (final q in items) {
      expect((q['explanation'] as Map)['text'], isNotEmpty);
      expect((q['source'] as Map)['origin'], 'original');
    }
  });
}
