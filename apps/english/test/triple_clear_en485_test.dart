import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/lesson_scope.dart';
import 'package:lelexue_english/domain/triple_clear_adapter.dart';
import 'package:lelexue_english/domain/triple_clear_round.dart';

// EN-T-485：三合一消除——不出死局、词跟课走、乱点拿不到满星。
Map<String, dynamic> _data() =>
    jsonDecode(File('assets/data/pep/match_clear.json').readAsStringSync())
        as Map<String, dynamic>;

TripleClearRound _round(int u, int n, int seed) {
  final pairs = tripleClearFromJson(
    _data(),
    'unit$u',
    lesson: n,
    seed: seed,
  )!;
  return TripleClearRound(pairs: pairs, seed: seed, keepOrder: true);
}

/// 照界面上的手指提示玩：有同组牌就取；没有就按建议取牌或放回。返回是否在步数内通关。
bool _playWithHints(TripleClearRound r) {
  for (var step = 0; step < 100 && !r.isFinished; step++) {
    final h = r.hint;
    if (h != null) {
      r.pick(h);
      continue;
    }
    final s = r.suggestion;
    if (s == null) return false;
    s.$2 ? r.putBack(s.$1) : r.pick(s.$1);
  }
  return r.isFinished;
}

void main() {
  test('六个单元每课：词都出自本课和已学各课，不出后面课的词', () {
    final data = _data();
    for (var u = 1; u <= 6; u++) {
      final tag = {
        for (final p in ((data['units'] as Map)['unit$u'] as Map)['pairs'] as List)
          (p as Map)['en']: lessonTagOf(p),
      };
      for (var n = 1; n <= 3; n++) {
        for (var seed = 0; seed < 5; seed++) {
          final pairs = tripleClearFromJson(data, 'unit$u', lesson: n, seed: seed);
          expect(pairs, isNotNull, reason: 'Unit $u 第$n课够 3 组');
          final r = TripleClearRound(pairs: pairs!, seed: seed, keepOrder: true);
          for (final c in r.cards) {
            expect(tag[c.label] ?? 0, lessThanOrEqualTo(n), reason: c.label);
          }
        }
      }
    }
  });

  test('六个单元每课、多个种子：牌序都能通关，照提示玩也能玩到结算（不出死局）', () {
    for (var u = 1; u <= 6; u++) {
      for (var n = 1; n <= 3; n++) {
        for (var seed = 0; seed < 12; seed++) {
          final r = _round(u, n, seed);
          expect(r.solvableDeal, isTrue, reason: 'Unit $u 第$n课 种子$seed');
          expect(r.perfectDeal, isTrue, reason: '满星拿得到 Unit $u 第$n课 种子$seed');
          expect(_playWithHints(r), isTrue, reason: 'Unit $u 第$n课 种子$seed 卡住');
          expect(r.clearedGroups, 3);
        }
      }
    }
  });

  test('乱点（不看提示、满了随手放回）几乎拿不到满星：满星要求没有放回、没有放着同组牌不取', () {
    var zero = 0;
    const runs = 60;
    for (var k = 0; k < runs; k++) {
      final r = _round(1 + k % 6, 1 + k % 3, k);
      final rng = Random(k);
      for (var step = 0; step < 400 && !r.isFinished; step++) {
        if (r.tray.length < r.trayCapacity) {
          final pk = r.pickable..shuffle(rng);
          r.pick(pk.first);
        } else {
          r.putBack(r.tray[rng.nextInt(r.tray.length)]);
        }
      }
      if (r.misses == 0) zero++;
    }
    expect(zero, lessThanOrEqualTo(runs ~/ 10), reason: '乱点 $runs 局里满星太多：$zero');
  });

  test('不看提示去取别的牌，记一次「走弯路」；照提示取不记', () {
    final r = _round(1, 1, 3);
    r.pick(r.pickable.first);
    expect(r.misses, 0, reason: '托盘里没有牌时随便取不算');
    final h = r.hint;
    if (h != null) {
      final other = r.pickable.firstWhere(
        (i) => r.cards[i].pairId != r.cards[r.tray.first].pairId,
        orElse: () => -1,
      );
      if (other >= 0) {
        r.pick(other);
        expect(r.avoidablePicks, 1);
      }
    }
    final r2 = _round(1, 1, 3);
    expect(_playWithHints(r2), isTrue);
    expect(r2.avoidablePicks, 0);
    expect(r2.misses, 0, reason: '照提示玩一路下来没有走弯路，满星');
  });
}
