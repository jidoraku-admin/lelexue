import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/sentence_blocks_adapter.dart';
import 'package:lelexue_english/domain/sentence_blocks_round.dart';

// EN-T-650：句子积木——每句带中文；并列词（red and pink、air, water and sun）换个顺序也算对。
void main() {
  Map<String, dynamic> unit(int u) =>
      jsonDecode(File('assets/data/pep/unit$u.json').readAsStringSync())
          as Map<String, dynamic>;

  test('六个单元每句积木都带中文', () {
    for (var u = 1; u <= 6; u++) {
      final items = sentenceBlocksItemsFromUnitJson(unit(u), count: 1000);
      expect(items, isNotEmpty);
      for (final i in items) {
        expect(i.zh, isNotEmpty, reason: 'U$u ${i.sentence}');
      }
    }
  });

  SentenceBlocksItem find(int u, String s) => sentenceBlocksItemsFromUnitJson(
    unit(u),
    count: 1000,
  ).firstWhere((i) => i.sentence == s);

  /// 按给定的词面顺序把牌放进各槽，返回是否拼对。
  bool play(SentenceBlocksItem item, List<String> order) {
    final r = SentenceBlocksRound(items: [item]);
    final parts = [for (var i = 0; i < item.chunks.length; i++) 'p$i'];
    for (var s = 0; s < order.length; s++) {
      final k = parts.indexWhere(
        (p) => item.chunks[int.parse(p.substring(1))] == order[s],
      );
      r.engine.place('s$s', parts[k]);
    }
    return r.submit();
  }

  test('并列词换顺序也对，拼好的整句标点按位置补回', () {
    final a = find(5, 'I like red and pink.');
    expect(a.swap.length, 2);
    expect(play(a, ['I', 'like', 'pink', 'and', 'red']), isTrue);
    final r = SentenceBlocksRound(items: [a]);
    expect(play(a, ['I', 'like', 'red', 'and', 'pink']), isTrue);
    expect(r.builtSentence, isNotEmpty);

    final b = find(5, 'Red and blue make purple.');
    expect(b.chunks.first, 'red');
    expect(play(b, ['blue', 'and', 'red', 'make', 'purple.']), isTrue);

    final c = find(4, 'Plants need air, water and sun.');
    expect(c.swap.length, 3);
    expect(play(c, ['Plants', 'need', 'sun', 'water', 'and', 'air']), isTrue);
  });

  test('词块放错位置仍判错；固定搭配 up and down 不换', () {
    final a = find(5, 'I like red and pink.');
    expect(play(a, ['like', 'I', 'red', 'and', 'pink']), isFalse);
    expect(play(a, ['I', 'like', 'and', 'red', 'pink']), isFalse);
    final j = find(5, 'Jump up and down.');
    expect(j.swap, isEmpty);
    expect(play(j, ['Jump', 'down.', 'and', 'up']), isFalse);
  });
}
