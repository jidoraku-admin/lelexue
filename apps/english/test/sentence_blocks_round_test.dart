import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/sentence_blocks_adapter.dart';
import 'package:lelexue_english/domain/sentence_blocks_round.dart';

SentenceBlocksItem _item(String s) =>
    SentenceBlocksItem(id: s, sentence: s, chunks: splitSentence(s));

/// 按正确词块把句子拼好（块 id 为 p<下标>，相同词任取一个）。
void _fill(SentenceBlocksRound r, {int upTo = -1}) {
  final c = r.current.chunks;
  final n = upTo < 0 ? c.length : upTo;
  final used = <String>{};
  for (var i = 0; i < n; i++) {
    final cur = r.engine.placements['s$i'];
    if (cur != null && c[int.parse(cur.substring(1))] == c[i]) used.add(cur);
  }
  for (var i = 0; i < n; i++) {
    final cur = r.engine.placements['s$i'];
    if (cur != null && c[int.parse(cur.substring(1))] == c[i]) continue;
    for (var k = 0; k < c.length; k++) {
      final id = 'p$k';
      if (c[k] == c[i] &&
          !used.contains(id) &&
          !r.engine.placements.values.contains(id)) {
        r.engine.place('s$i', id);
        used.add(id);
        break;
      }
    }
  }
}

/// 最后两块对调：词块顺序错。
void _fillWrong(SentenceBlocksRound r) {
  final n = r.current.chunks.length;
  _fill(r, upTo: n - 2);
  r.engine.place('s${n - 2}', 'p${n - 1}');
  r.engine.place('s${n - 1}', 'p${n - 2}');
}

void main() {
  test('拼对进下一句，一组结束给出已学句子', () {
    final r = SentenceBlocksRound(
      items: [_item("What's your name?"), _item('Nice to meet you.')],
    );
    _fill(r);
    expect(r.submit(), isTrue);
    expect(r.itemDone, isTrue);
    expect(r.isFinished, isFalse);
    r.next();
    _fill(r);
    expect(r.submit(), isTrue);
    expect(r.isFinished, isTrue);
    expect(r.learned.map((s) => s.sentence), [
      "What's your name?",
      'Nice to meet you.',
    ]);
    expect(r.scorer.correctIds.length, 2);
  });

  test('顺序错：已对的块保留，可重来，不扣分不结束', () {
    final r = SentenceBlocksRound(items: [_item('Nice to meet you.')]);
    _fillWrong(r);
    expect(r.submit(), isFalse);
    expect(r.engine.isLocked('s0'), isTrue);
    expect(r.filledCorrect, 2);
    expect(r.itemDone, isFalse);
    expect(r.scorer.score, 0);
    r.engine.clear();
    _fill(r);
    expect(r.submit(), isTrue);
  });

  test('同一句连续答错 2 次降档：先给第一块，后面的句子也先给', () {
    final r = SentenceBlocksRound(
      items: [_item('Nice to meet you.'), _item("What's your name?")],
    );
    _fillWrong(r);
    r.submit();
    expect(r.simplified, isFalse);
    r.engine.clear();
    _fillWrong(r);
    r.submit();
    expect(r.simplified, isTrue);
    expect(r.justSimplified, isTrue);
    r.engine.clear();
    _fill(r);
    expect(r.submit(), isTrue);
    r.next();
    expect(r.engine.placements['s0'], isNotNull);
  });

  test('相同词块可互换（to ... to）', () {
    final r = SentenceBlocksRound(items: [_item('Nice to meet to you.')]);
    r.engine.place('s0', 'p0');
    r.engine.place('s1', 'p3');
    r.engine.place('s2', 'p2');
    r.engine.place('s3', 'p1');
    r.engine.place('s4', 'p4');
    expect(r.submit(), isTrue);
  });

  test('适配层：切词块、跳过模板句、拆「/」、词块数受限', () {
    final items = sentenceBlocksItemsFromUnitJson({
      'sentences': ['Hello! / Hi!', "I'm ___.", 'Nice to meet you.', 'Yes.'],
    }, count: 10);
    final ids = items.map((e) => e.id).toSet();
    expect(ids, {'Nice to meet you.'});
    expect(splitSentence('Nice  to meet you.'), ['Nice', 'to', 'meet', 'you.']);
    expect(splitSentence('Nice to meet you.').join(' '), 'Nice to meet you.');
  });

  for (final n in [1, 2]) {
    test('数据驱动：Unit $n 句子不改代码即可玩', () {
      final json = jsonDecode(
        File('assets/data/pep/unit$n.json').readAsStringSync(),
      ) as Map<String, dynamic>;
      final items = sentenceBlocksItemsFromUnitJson(json, seed: 3);
      expect(items, isNotEmpty);
      expect(items.length, lessThanOrEqualTo(8));
      final r = SentenceBlocksRound(items: items);
      for (var i = 0; i < items.length; i++) {
        _fill(r);
        expect(r.submit(), isTrue, reason: r.current.sentence);
        r.next();
      }
      expect(r.isFinished, isTrue);
      expect(r.learned.length, items.length);
    });
  }
}
