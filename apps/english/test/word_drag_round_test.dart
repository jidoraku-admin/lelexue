import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/item_result.dart';
import 'package:lelexue_english/domain/unit_loader.dart';
import 'package:lelexue_english/domain/word_drag_adapter.dart';
import 'package:lelexue_english/domain/word_drag_round.dart';

WordDragItem _item(String w) =>
    WordDragItem(id: w, word: w, parts: splitForDrag(w));

/// 按正确字母把块放进槽位（块 id 为 p<下标>，相同字母任取一个）。
void _fill(WordDragRound r, {int upTo = -1}) {
  final parts = r.current.parts;
  final n = upTo < 0 ? parts.length : upTo;
  final used = <String>{};
  for (var i = 0; i < n; i++) {
    final cur = r.engine.placements['s$i'];
    if (cur != null && parts[int.parse(cur.substring(1))] == parts[i]) {
      used.add(cur);
      continue;
    }
  }
  for (var i = 0; i < n; i++) {
    final cur = r.engine.placements['s$i'];
    if (cur != null && parts[int.parse(cur.substring(1))] == parts[i]) continue;
    for (var k = 0; k < parts.length; k++) {
      final id = 'p$k';
      if (parts[k] == parts[i] &&
          !used.contains(id) &&
          !r.engine.placements.values.contains(id)) {
        r.engine.place('s$i', id);
        used.add(id);
        break;
      }
    }
  }
}

void _fillWrong(WordDragRound r) {
  final parts = r.current.parts;
  // 把最后两块对调放：slot0..n-3 对，最后两个槽位互换。
  _fill(r, upTo: parts.length - 2);
  final a = parts.length - 2, b = parts.length - 1;
  r.engine.place('s$a', 'p$b');
  r.engine.place('s$b', 'p$a');
}

void main() {
  test('拼对进下一词，一组结束给出已学词', () {
    final r = WordDragRound(items: [_item('cat'), _item('dog')]);
    expect(r.current.word, 'cat');
    _fill(r);
    expect(r.submit(), isTrue);
    expect(r.wordDone, isTrue);
    expect(r.isFinished, isFalse);
    r.next();
    expect(r.current.word, 'dog');
    _fill(r);
    expect(r.submit(), isTrue);
    expect(r.isFinished, isTrue);
    expect(r.learned.map((w) => w.word), ['cat', 'dog']);
    expect(r.scorer.correctIds, ['cat', 'dog']);
  });

  test('拼错已对的块保留，可重拼，不扣分不结束', () {
    final r = WordDragRound(items: [_item('bus')]);
    _fillWrong(r);
    expect(r.submit(), isFalse);
    expect(r.engine.isLocked('s0'), isTrue);
    expect(r.filledCorrect, 1);
    expect(r.wordDone, isFalse);
    expect(r.scorer.score, 0);
    r.engine.clear();
    _fill(r);
    expect(r.submit(), isTrue);
    expect(r.filledCorrect, 3);
  });

  test('EN-T-802：每个词的首答结果被记下（答错过的词记为未首答对）', () {
    final r = WordDragRound(items: [_item('bus'), _item('pen')]);
    _fillWrong(r);
    expect(r.submit(), isFalse);
    r.engine.clear();
    _fill(r);
    expect(r.submit(), isTrue);
    r.next();
    _fill(r);
    expect(r.submit(), isTrue);
    expect(r.itemResults, [
      const ItemResult('bus', firstTry: false),
      const ItemResult('pen', firstTry: true),
    ]);
  });

  test('同一词连续答错 2 次降档：先给第一块，且后面的词也先给', () {
    final r = WordDragRound(items: [_item('bus'), _item('pen')]);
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

  test('相同字母的块可互换（ball 的两个 l）', () {
    final r = WordDragRound(items: [_item('ball')]);
    // 反着放两个 l。
    final l = [
      for (var i = 0; i < 4; i++)
        if (r.current.parts[i] == 'l') 'p$i',
    ];
    r.engine.place('s0', 'p0');
    r.engine.place('s1', 'p1');
    r.engine.place('s2', l.last);
    r.engine.place('s3', l.first);
    expect(r.submit(), isTrue);
  });

  test('适配层：无拆分按字母切，空格与标点各占一块，拼回原词', () {
    expect(splitForDrag('cat'), ['c', 'a', 't']);
    expect(splitForDrag('a b!'), ['a', ' ', 'b', '!']);
    expect(splitForDrag('a b!').join(), 'a b!');
  });

  for (final n in [1, 2]) {
    test('数据驱动：Unit $n 词表不改代码即可玩', () {
      final src = File('assets/data/pep/unit$n.json').readAsStringSync();
      final unit = const UnitLoader().parse(src);
      final items = wordDragItemsFromUnit(unit, seed: 3);
      expect(items, isNotEmpty);
      expect(items.length, lessThanOrEqualTo(12));
      final r = WordDragRound(items: items);
      for (var i = 0; i < items.length; i++) {
        expect(r.current.parts.length, lessThanOrEqualTo(12));
        _fill(r);
        expect(r.submit(), isTrue, reason: r.current.word);
        r.next();
      }
      expect(r.isFinished, isTrue);
      expect(r.learned.length, items.length);
    });
  }

  test('适配层：块数超过 12 的词被跳过', () {
    final unit = const UnitLoader().parse(
      File('assets/data/pep/unit1.json').readAsStringSync(),
    );
    for (final it in wordDragItemsFromUnit(unit, count: 100)) {
      expect(it.parts.length, lessThanOrEqualTo(WordDragRound.maxSlots));
    }
  });
}
