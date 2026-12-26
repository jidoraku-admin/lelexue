import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/match_clear_adapter.dart';
import 'package:lelexue_english/domain/match_clear_round.dart';

List<MatchPair> _pairs(int n) => [
  for (var i = 0; i < n; i++) MatchPair(id: 'w$i', en: 'w$i', zh: '词$i'),
];

int _partner(MatchClearRound r, int i) => [
  for (var j = 0; j < r.board.length; j++)
    if (j != i &&
        !r.cleared.contains(j) &&
        r.board[j].pairId == r.board[i].pairId)
      j,
].first;

int _firstLive(MatchClearRound r) => List.generate(
  r.board.length,
  (i) => i,
).firstWhere((i) => !r.cleared.contains(i));

/// 找一张与 [i] 不成对的牌。
int _other(MatchClearRound r, int i) =>
    List.generate(r.board.length, (j) => j).firstWhere(
      (j) =>
          j != i &&
          !r.cleared.contains(j) &&
          r.board[j].pairId != r.board[i].pairId,
    );

void main() {
  test('每对中英各一张，位置随机散放，不再每对都相邻（EN-T-507）', () {
    var notAdjacent = 0;
    for (var seed = 0; seed < 20; seed++) {
      final r = MatchClearRound(pairs: _pairs(8), rows: 4, cols: 4, seed: seed);
      for (var i = 0; i < 16; i++) {
        final p = _partner(r, i);
        expect(r.board[i].isEnglish, isNot(r.board[p].isEnglish));
        if (!r.adjacent(i, p)) notAdjacent++;
      }
    }
    expect(notAdjacent, greaterThan(20 * 16 ~/ 2), reason: '大多数搭档应不挨着');
  });

  test('相邻配对即消除，清空棋盘完成并产出已学内容', () {
    final r = MatchClearRound(pairs: _pairs(2), rows: 2, cols: 2, seed: 1);
    expect(r.totalPairs, 2);
    while (!r.isFinished) {
      final i = _firstLive(r);
      expect(r.tap(i), MatchTap.selected);
      expect(r.tap(_partner(r, i)), MatchTap.cleared);
    }
    expect(r.clearedPairs, 2);
    expect(r.learned.toSet(), {'w0', 'w1'});
    expect(r.tap(0), MatchTap.ignored);
  });

  test('选错：取消选择、不扣分，可重来', () {
    final r = MatchClearRound(pairs: _pairs(8), rows: 4, cols: 4, seed: 2);
    final i = _firstLive(r);
    r.tap(i);
    expect(r.tap(_other(r, i)), MatchTap.wrong);
    expect(r.selected, isNull);
    expect(r.scorer.score, 0);
    expect(r.cleared, isEmpty);
    r.tap(i);
    expect(r.tap(_partner(r, i)), MatchTap.cleared);
    expect(r.totalWrong, 1);
  });

  test('点同一张取消选择', () {
    final r = MatchClearRound(pairs: _pairs(2), rows: 2, cols: 2);
    r.tap(0);
    expect(r.tap(0), MatchTap.deselected);
    expect(r.selected, isNull);
  });

  test('连续答错 2 次降档：选牌后高亮搭档；答对后连错清零', () {
    final r = MatchClearRound(pairs: _pairs(8), rows: 4, cols: 4, seed: 3);
    final i = _firstLive(r);
    r.tap(i);
    r.tap(_other(r, i));
    expect(r.simplified, isFalse);
    r.tap(i);
    expect(r.tap(_other(r, i)), MatchTap.wrong);
    expect(r.simplified, isTrue);
    expect(r.justSimplified, isTrue);
    r.tap(i);
    expect(r.justSimplified, isFalse);
    expect(r.hint, _partner(r, i));
    expect(r.tap(_partner(r, i)), MatchTap.cleared);
    expect(r.wrongStreak, 0);
  });

  test('adjacent 判定只认上下左右', () {
    final r = MatchClearRound(pairs: _pairs(8), rows: 4, cols: 4, seed: 4);
    expect(r.adjacent(0, 1), isTrue);
    expect(r.adjacent(0, 4), isTrue);
    expect(r.adjacent(0, 5), isFalse);
    expect(r.adjacent(3, 4), isFalse);
  });

  test('适配层：缺单元、网格非法、词对不足均为 null；重复词去重', () {
    Map<String, dynamic> unit(List grid, int n) => {
      'units': {
        'u': {
          'grid': grid,
          'pairs': [
            for (var i = 0; i < n; i++) {'en': 'a$i', 'zh': '甲$i'},
            {'en': 'a0', 'zh': '重复'},
          ],
        },
      },
    };
    expect(matchClearFromJson(unit([2, 2], 2), 'zzz'), isNull);
    expect(matchClearFromJson(unit([3, 2], 3), 'u'), isNull);
    expect(matchClearFromJson(unit([2, 4], 3), 'u'), isNull);
    final ok = matchClearFromJson(unit([2, 4], 4), 'u')!;
    expect(ok.pairs.length, 4);
  });

  final data = jsonDecode(
    File('assets/data/pep/match_clear.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  for (final n in [1, 2, 3]) {
    test('数据驱动：Unit $n 不改代码即可玩', () {
      final cfg = matchClearFromJson(data, 'unit$n')!;
      final r = MatchClearRound(
        pairs: cfg.pairs,
        rows: cfg.rows,
        cols: cfg.cols,
        seed: 5,
      );
      while (!r.isFinished) {
        final i = _firstLive(r);
        r.tap(i);
        expect(r.tap(_partner(r, i)), MatchTap.cleared);
      }
      expect(r.learned.length, r.totalPairs);
    });
  }
}
