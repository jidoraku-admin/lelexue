import 'package:lelexue_chinese/data/asset_paths.dart';

import 'volume_paths.dart';

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/domain/word_chain_rule.dart';
import 'package:shared/question/question_validator.dart';

/// CH-11-b3（语文-26）：词语接龙题按题目契约 v1 录入。
/// 链规则与 CH-07-a（word_chain_rule.dart）一致：接龙字相同且词语不同可相接。
const _registry = <String, String>{'chinese.word_chain': 'multi'};

void main() {
  final items =
      ((jsonDecode(
                File(
                  '$testDocsDataDir/chinese-$defaultChineseVolume-unit1-wordchain-items.json',
                ).readAsStringSync(),
              ) as Map<String, dynamic>)['items']
              as List)
          .cast<Map<String, dynamic>>();
  final chars = jsonDecode(
    File('$testDocsDataDir/chinese-$defaultChineseVolume-unit1-chars.json')
        .readAsStringSync(),
  ) as Map<String, dynamic>;
  final lessonChars = <int, Set<String>>{
    for (final l in (chars['lessons'] as List).cast<Map>())
      l['lesson'] as int: {
        ...(l['chars'] as List).cast<String>(),
        ...((l['gridChars'] as List?) ?? const []).cast<String>(),
      },
  };

  final volWords =
      ((jsonDecode(
                File(
                  '$testDocsDataDir/chinese-$defaultChineseVolume-word-list.json',
                ).readAsStringSync(),
              ) as Map<String, dynamic>)['lessons']
              as Map<String, dynamic>)
          .values
          .expand((l) => (l as List).cast<String>())
          .toSet();

  test('每道题通过契约 v1 校验（V1–V10），状态为 pending_review，id 与知识点唯一', () {
    expect(items, isNotEmpty);
    for (final q in items) {
      expect(
        validateQuestion(q, registry: _registry),
        isEmpty,
        reason: q['id'] as String,
      );
      expect(q['status'], 'pending_review');
    }
    expect(items.map((q) => q['id']).toSet().length, items.length);
    final kps = items.expand((q) => q['knowledgePoints'] as List).toList();
    expect(kps.toSet().length, kps.length);
  });

  test('indexes 与 CH-07-a 的 canLink 判定完全一致，且至少一张可出、至少一张不可出', () {
    for (final q in items) {
      final id = q['id'] as String;
      final p =
          (q['params'] as Map<String, dynamic>)['chain']
              as Map<String, dynamic>;
      expect(p['rule'], 'same-key', reason: id);
      final words = [
        for (final o in q['options'] as List) (o as Map)['text'] as String,
      ];
      final keys = (p['keys'] as List).cast<String>();
      expect(keys.length, words.length, reason: id);
      final start = WordCard(
        id: 's',
        word: p['startWord'] as String,
        key: p['startKey'] as String,
      );
      final cards = [
        for (var i = 0; i < words.length; i++)
          WordCard(id: 'c$i', word: words[i], key: keys[i]),
      ];
      for (final c in [start, ...cards]) {
        expect(validateWordCard(c), isNull, reason: id);
      }
      expect({...words, start.word}.length, words.length + 1, reason: id);
      final playable = [
        for (var i = 0; i < cards.length; i++)
          if (canLink(start, cards[i])) i,
      ];
      expect((q['answer'] as Map)['indexes'], playable, reason: id);
      expect(playable, isNotEmpty, reason: id);
      expect(playable.length, lessThan(cards.length), reason: id);
    }
  });

  test('接龙字为本课生字或词语表共字，解析非空且为原创（0003、0016）', () {
    for (final q in items) {
      final id = q['id'] as String;
      final params = q['params'] as Map<String, dynamic>;
      final key = (params['chain'] as Map)['startKey'] as String;
      // 决定 0089、0090：接龙字是本课生字，或词语表内至少两个词的共字。
      expect(
        lessonChars[params['lesson']]!.contains(key) ||
            volWords.where((w) => w.contains(key)).length >= 2,
        isTrue,
        reason: id,
      );
      expect((q['stem'] as Map)['text'], contains(key), reason: id);
      expect((q['explanation'] as Map)['text'], isNotEmpty, reason: id);
      expect((q['source'] as Map)['origin'], 'original', reason: id);
    }
  });
}
