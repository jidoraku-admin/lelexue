import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/domain/word_chain_session.dart';

import 'volume_paths.dart';

// CH-124：接龙手牌按「单元号＋题 id」固定洗牌，第 1 张牌可接的占比 ≤50%，key 与词一一对应。
void main() {
  test('33 题手牌：第 1 张为可接牌的占比 ≤50%，洗牌稳定，词与 key 对应不变', () {
    var total = 0;
    var firstLinkable = 0;
    for (var u = 1; u <= 8; u++) {
      final raw = jsonDecode(
        File('$testVolumeDir/chinese-unit$u-wordchain-items.json')
            .readAsStringSync(),
      ) as Map<String, dynamic>;
      final a = parseWordChainRounds(raw);
      final b = parseWordChainRounds(raw);
      final items = raw['items'] as List;
      for (var i = 0; i < a.length; i++) {
        total++;
        final r = a[i];
        if (r.hand.first.key == r.start.key) firstLinkable++;
        expect(
          r.hand.map((c) => c.word).toList(),
          b[i].hand.map((c) => c.word).toList(),
        );
        final item = items[i] as Map;
        final opts = [
          for (final o in item['options'] as List) (o as Map)['text'] as String,
        ];
        final keys = (item['params'] as Map)['chain']['keys'] as List;
        for (final c in r.hand) {
          expect(keys[opts.indexOf(c.word)], c.key, reason: r.id);
        }
      }
    }
    expect(total, 33);
    expect(firstLinkable / total, lessThanOrEqualTo(0.5));
  });
}
