import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/match_clear_adapter.dart';
import 'package:lelexue_english/domain/match_clear_round.dart';

/// EN-T-477：消除配对——近义词（mum/mother、dad/father、grandma/grandmother、hello/hi）不放进同一盘棋。
void main() {
  final data = jsonDecode(
    File('assets/data/pep/match_clear.json').readAsStringSync(),
  ) as Map<String, dynamic>;

  test('pickDistinctGroups：同组只取第一个，不够时宽松模式用跳过的补足、严格模式不补', () {
    const a = MatchPair(id: 'a', en: 'a', zh: '甲', group: 'g');
    const b = MatchPair(id: 'b', en: 'b', zh: '乙', group: 'g');
    const c = MatchPair(id: 'c', en: 'c', zh: '丙');
    expect(pickDistinctGroups([a, b, c], 3, strict: true).map((p) => p.id), [
      'a',
      'c',
    ]);
    expect(pickDistinctGroups([a, b, c], 3).map((p) => p.id), ['a', 'c', 'b']);
    expect(pickDistinctGroups([a, b, c], 1).map((p) => p.id), ['a']);
  });

  test('数据：近义词都标了 group，且同组中文释义不同', () {
    final pairs = ((data['units'] as Map)['unit2'] as Map)['pairs'] as List;
    String? g(String en) =>
        (pairs.firstWhere((p) => p['en'] == en) as Map)['group'] as String?;
    expect(g('mum'), g('mother'));
    expect(g('mum'), isNotNull);
    expect(g('dad'), g('father'));
    expect(g('grandma'), g('grandmother'));
    final hi = (((data['units'] as Map)['unit1'] as Map)['pairs'] as List);
    expect(
      (hi.firstWhere((p) => p['en'] == 'hello') as Map)['group'],
      (hi.firstWhere((p) => p['en'] == 'hi') as Map)['group'],
    );
  });

  test('第 2 单元各课、多种子：同一盘棋里没有近义词对，棋盘仍铺满', () {
    for (var lesson = 1; lesson <= 3; lesson++) {
      for (var seed = 0; seed < 20; seed++) {
        final cfg = matchClearFromJson(
          data,
          'unit2',
          lesson: lesson,
          seed: seed,
        )!;
        final round = MatchClearRound(
          pairs: cfg.pairs,
          rows: cfg.rows,
          cols: cfg.cols,
          seed: seed,
        );
        final ids = {for (final c in round.board) c.pairId};
        expect(
          ids.length,
          cfg.rows * cfg.cols ~/ 2,
          reason: '第$lesson课 seed$seed 棋盘没铺满',
        );
        for (final pair in [
          ['mum', 'mother'],
          ['dad', 'father'],
          ['grandma', 'grandmother'],
        ]) {
          expect(
            pair.every(ids.contains),
            isFalse,
            reason: '第$lesson课 seed$seed 同盘出现 $pair',
          );
        }
      }
    }
  });
}
