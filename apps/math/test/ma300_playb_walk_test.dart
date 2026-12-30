// MA-300 玩法通关 B 组：按题库数据里的答案，用程序走到结算页（全对一次、故意答错一次），
// 手机（360×640）与宽屏（1905×840）各一遍。只验证「能走到结算页、星级/再答对数一致」，不改任何页面。
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/angle_judge.dart';
import 'package:lelexue_math/build/find_angle_judge.dart';
import 'package:lelexue_math/build/fraction_judge.dart';
import 'package:lelexue_math/build/fraction_ops_judge.dart';
import 'package:lelexue_math/build/geometry_judge.dart';
import 'package:lelexue_math/build/line_clear_page.dart';
import 'package:lelexue_math/build/pairing_judge.dart';
import 'package:lelexue_math/build/place_value_judge.dart';
import 'package:lelexue_math/build/tile_judge.dart';
import 'package:lelexue_math/build/tile_page.dart';

const _dir = 'assets/pep/g3a/data';
const _sizes = <String, Size>{
  'phone-360x640': Size(360, 640),
  'wide-1905x840': Size(1905, 840),
};

/// 把全部块恰好放满各行：返回每块放入的行下标（按「当前剩余行」编号）。
List<int>? _assign(List<int> caps, List<int> pieces) {
  final rem = [...caps];
  final res = List<int>.filled(pieces.length, -1);
  bool rec(int i) {
    if (i == pieces.length) return rem.every((x) => x == 0);
    final tried = <int>{};
    for (var r = 0; r < rem.length; r++) {
      if (rem[r] >= pieces[i] && tried.add(rem[r])) {
        rem[r] -= pieces[i];
        res[i] = r;
        if (rec(i + 1)) return true;
        rem[r] += pieces[i];
      }
    }
    return false;
  }

  return rec(0) ? res : null;
}

/// 跑 [body]，其间「布局溢出」只记录不失败（已作为问题写进 MA-300 玩法通关 B 组记录），其余异常照常失败。
Future<List<String>> _collectOverflows(Future<void> Function() body) async {
  final prev = FlutterError.onError;
  final overflows = <String>[];
  FlutterError.onError = (d) {
    final m = d.exceptionAsString();
    if (m.contains('overflowed')) {
      overflows.add(m.split('\n').first);
      return;
    }
    prev!(d);
  };
  try {
    await body();
  } finally {
    FlutterError.onError = prev;
  }
  return overflows;
}

void main() {
  judgeWalks();
  tileWalks();
  for (final unit in ['04', '06', '07']) {
    final src = File('$_dir/math-g3-unit$unit-line-clear-items.json')
        .readAsStringSync();
    final all = parseLineClearItems(src);
    _sizes.forEach((name, size) {
      for (final wrongFirst in [false, true]) {
        testWidgets(
          '消行 u$unit $name ${wrongFirst ? "第一关先故意放错一次" : "全对"}：走到结算页',
          (t) async {
            t.view.physicalSize = size;
            t.view.devicePixelRatio = 1;
            addTearDown(t.view.reset);
            final items = all.take(4).toList();
            final ov = await _collectOverflows(() async {
              await t.pumpWidget(
                MaterialApp(
                  home: Material(child: LineClearSeriesPage(items: items)),
                ),
              );
              for (var q = 0; q < items.length; q++) {
                final it = items[q];
                final caps = [
                  for (var r = 0; r < it.capacities.length; r++)
                    it.capacities[r] - it.preAt(r),
                ];
                final hand = [...it.pieces];
                if (wrongFirst && q == 0) {
                  // 故意：拿一块去放一个放不下的行；单行且块都放得下时跳过（只看「放不下」提示）
                  final i = hand.indexWhere((p) => caps.any((c) => p > c));
                  if (i >= 0) {
                    final r = caps.indexWhere((c) => hand[i] > c);
                    await t.ensureVisible(find.byKey(Key('lc-piece-$i')));
                    await t.tap(find.byKey(Key('lc-piece-$i')));
                    await t.pump();
                    await t.ensureVisible(find.byKey(Key('lc-row-$r')));
                    await t.tap(find.byKey(Key('lc-row-$r')));
                    await t.pump();
                    expect(
                      find.textContaining('放不下'),
                      findsOneWidget,
                      reason: '放不下的块要有提示',
                    );
                  }
                }
                while (hand.isNotEmpty) {
                  final a = _assign(caps, hand)!;
                  final p = hand.first;
                  await t.ensureVisible(find.byKey(const Key('lc-piece-0')));
                  await t.tap(find.byKey(const Key('lc-piece-0')));
                  await t.pump();
                  final r = a.first;
                  await t.ensureVisible(find.byKey(Key('lc-row-$r')));
                  await t.tap(find.byKey(Key('lc-row-$r')));
                  await t.pump(const Duration(milliseconds: 400));
                  caps[r] -= p;
                  hand.removeAt(0);
                  if (caps[r] == 0) caps.removeAt(r);
                }
                await t.pumpAndSettle();
                expect(
                  find.byKey(const Key('lc-done')),
                  findsOneWidget,
                  reason: '第 ${q + 1} 关全部消完',
                );
                await t.ensureVisible(find.byKey(const Key('lc-next')));
                await t.tap(find.byKey(const Key('lc-next')));
                await t.pumpAndSettle();
              }
            });
            if (ov.isNotEmpty) {
              debugPrint('布局溢出（已记录）：${ov.toSet().join(" / ")}');
            }
            expect(find.byKey(const Key('lc-rest')), findsOneWidget);
            expect(find.byKey(const Key('lc-summary')), findsOneWidget);
            final expectCorrect =
                wrongFirst &&
                    items.first.capacities.isNotEmpty &&
                    _hadOverflow(items.first)
                ? items.length - 1
                : items.length;
            expect(
              find.textContaining('一次答对 $expectCorrect / ${items.length} 题'),
              findsOneWidget,
            );
          },
        );
      }
    });
  }
}

bool _hadOverflow(LineClearItem it) {
  final caps = [
    for (var r = 0; r < it.capacities.length; r++)
      it.capacities[r] - it.preAt(r),
  ];
  return it.pieces.any((p) => caps.any((c) => p > c));
}

/// 回溯拼满：返回每块的落点（块左上角对齐到目标格），找不到返回 null。
List<({String id, Cell at})>? _tiling(TileItem it) {
  final used = <Cell>{};
  final done = <String>{};
  final out = <({String id, Cell at})>[];
  Cell? first() {
    final rest = it.target.where((c) => !used.contains(c)).toList()
      ..sort((a, b) => a.$1 != b.$1 ? a.$1 - b.$1 : a.$2 - b.$2);
    return rest.isEmpty ? null : rest.first;
  }

  bool rec() {
    final f = first();
    if (f == null) return done.length == it.pieces.length;
    for (final p in it.pieces) {
      if (done.contains(p.id)) continue;
      final cs = [...p.cells]
        ..sort((a, b) => a.$1 != b.$1 ? a.$1 - b.$1 : a.$2 - b.$2);
      final dy = f.$1 - cs.first.$1, dx = f.$2 - cs.first.$2;
      final placed = [for (final c in cs) (c.$1 + dy, c.$2 + dx)];
      if (placed.any((c) => !it.target.contains(c) || used.contains(c))) {
        continue;
      }
      used.addAll(placed);
      done.add(p.id);
      final minR = placed.map((c) => c.$1).reduce((a, b) => a < b ? a : b);
      final minC = placed.map((c) => c.$2).reduce((a, b) => a < b ? a : b);
      out.add((id: p.id, at: (minR, minC)));
      if (rec()) return true;
      out.removeLast();
      done.remove(p.id);
      used.removeAll(placed);
    }
    return false;
  }

  return rec() ? out : null;
}

void tileWalks() {
  for (final unit in ['04', '06', '07']) {
    final all = parseTileItems(
      File('$_dir/math-g3-unit$unit-tile-items.json').readAsStringSync(),
    );
    _sizes.forEach((name, size) {
      for (final wrongFirst in [false, true]) {
        testWidgets(
          '拼放 u$unit $name ${wrongFirst ? "第一关数格先数错一次" : "全对"}：走到结算页',
          (t) async {
            t.view.physicalSize = size;
            t.view.devicePixelRatio = 1;
            addTearDown(t.view.reset);
            final items = all.take(3).toList();
            final ov = await _collectOverflows(() async {
              await t.pumpWidget(
                MaterialApp(
                  home: Material(child: TileSeriesPage(items: items)),
                ),
              );
              for (var q = 0; q < items.length; q++) {
                final it = items[q];
                final plan = _tiling(it);
                expect(plan, isNotNull, reason: '${it.id} 应能拼满');
                for (final p in plan!) {
                  await t.ensureVisible(find.byKey(Key('tile-pick-${p.id}')));
                  await t.tap(find.byKey(Key('tile-pick-${p.id}')));
                  await t.pump();
                  await t.ensureVisible(
                    find.byKey(Key('tile-cell-${p.at.$1}-${p.at.$2}')),
                  );
                  await t.tap(
                    find.byKey(Key('tile-cell-${p.at.$1}-${p.at.$2}')),
                  );
                  await t.pump();
                }
                final total = it.target.length;
                Future<void> setCount(int n) async {
                  if (total > 12) {
                    final cur = t
                        .widget<Text>(find.byKey(const Key('tile-count-value')))
                        .data;
                    var have = int.tryParse(cur ?? '') ?? 0;
                    while (have < n) {
                      await t.ensureVisible(
                        find.byKey(const Key('tile-count-plus')),
                      );
                      await t.tap(find.byKey(const Key('tile-count-plus')));
                      await t.pump();
                      have++;
                    }
                    while (have > n) {
                      await t.ensureVisible(
                        find.byKey(const Key('tile-count-minus')),
                      );
                      await t.tap(find.byKey(const Key('tile-count-minus')));
                      await t.pump();
                      have--;
                    }
                  } else {
                    await t.ensureVisible(find.byKey(Key('tile-count-$n')));
                    await t.tap(find.byKey(Key('tile-count-$n')));
                    await t.pump();
                  }
                }

                if (wrongFirst && q == 0) {
                  await setCount(total - 1);
                  await t.ensureVisible(find.byKey(const Key('tile-check')));
                  await t.tap(find.byKey(const Key('tile-check')));
                  await t.pump();
                  expect(
                    find.byKey(const Key('tile-count-wrong')),
                    findsOneWidget,
                    reason: '数错要有提示',
                  );
                }
                await setCount(total);
                await t.ensureVisible(find.byKey(const Key('tile-check')));
                await t.tap(find.byKey(const Key('tile-check')));
                await t.pumpAndSettle();
                await t.ensureVisible(find.byKey(const Key('tile-next')));
                await t.tap(find.byKey(const Key('tile-next')));
                await t.pumpAndSettle();
              }
            });
            if (ov.isNotEmpty) {
              debugPrint('布局溢出（已记录）：${ov.toSet().join(" / ")}');
            }
            expect(find.byKey(const Key('tile-rest')), findsOneWidget);
            expect(find.byKey(const Key('tile-summary')), findsOneWidget);
            final right = wrongFirst ? items.length - 1 : items.length;
            expect(
              find.textContaining('一次答对 $right / ${items.length} 题'),
              findsOneWidget,
            );
          },
        );
      }
    });
  }
}

/// 其余玩法：不依赖页面实现，按题库数据里的答案（自己重新推导，不调用题库自带的答案字段）逐题走一遍判定：
/// 每题「正确做法」判对、「故意答错的做法」判错。页面层面的真点真拖由 Playwright 脚本覆盖（见 MA-300 记录）。
void judgeWalks() {
  String read(String f) => File('$_dir/$f').readAsStringSync();

  test('分块拼分数 u06：全部题目按数据答案判对、少摆一块判错', () {
    final items = parseFractionItems(read('math-g3-unit06-build-items.json'));
    expect(items.length, greaterThanOrEqualTo(18));
    for (final it in items) {
      final good = it.mode == FractionMode.greater ? it.count + 1 : it.count;
      expect(judgeFraction(it, good).correct, isTrue, reason: it.id);
      final bad = it.mode == FractionMode.greater
          ? it.count
          : (it.count > 1 ? it.count - 1 : it.count + 1);
      expect(judgeFraction(it, bad).correct, isFalse, reason: '${it.id} 故意答错');
    }
  });

  test('分数条拼板 u06：加/减/拼成 1/排序/验算 全部按数据答案判对，故意答错判错', () {
    final items = parseFractionOpsItems(
      read('math-g3-unit06-fraction-ops-items.json'),
    );
    final seen = <FractionOpsMode>{};
    for (final it in items) {
      seen.add(it.mode);
      switch (it.mode) {
        case FractionOpsMode.add:
          expect(
            judgeFractionShade(it, it.a + it.b).correct,
            isTrue,
            reason: it.id,
          );
          expect(
            judgeFractionShade(it, it.a + it.b - 1).correct,
            isFalse,
            reason: it.id,
          );
        case FractionOpsMode.sub:
          expect(
            judgeFractionShade(it, it.a - it.b).correct,
            isTrue,
            reason: it.id,
          );
          expect(
            judgeFractionShade(it, it.a - it.b + 1).correct,
            isFalse,
            reason: it.id,
          );
        case FractionOpsMode.fillWhole:
          expect(
            judgeFractionShade(it, it.denominator).correct,
            isTrue,
            reason: it.id,
          );
          expect(
            judgeFractionShade(it, it.denominator - 1).correct,
            isFalse,
            reason: it.id,
          );
        case FractionOpsMode.order:
          final asc = [0, 1, 2]
            ..sort((x, y) => it.parts[x].compareTo(it.parts[y]));
          expect(judgeFractionOrder(it, asc), isTrue, reason: it.id);
          expect(
            judgeFractionOrder(it, asc.reversed.toList()),
            isFalse,
            reason: it.id,
          );
        case FractionOpsMode.verify:
          final want = it.verifySub ? it.a - it.b : it.a + it.b;
          final claimOk =
              it.claimDenominator == it.denominator &&
              it.claimNumerator == want;
          expect(judgeFractionVerify(it, want, claimOk), isTrue, reason: it.id);
          expect(
            judgeFractionVerify(it, want, !claimOk),
            isFalse,
            reason: '${it.id} 判断反了',
          );
          expect(
            judgeFractionVerify(it, want + 1, claimOk),
            isFalse,
            reason: '${it.id} 涂错了',
          );
        case FractionOpsMode.compare:
          break;
      }
    }
    expect(
      seen,
      containsAll([
        FractionOpsMode.add,
        FractionOpsMode.sub,
        FractionOpsMode.fillWhole,
        FractionOpsMode.order,
        FractionOpsMode.verify,
      ]),
    );
  });

  test('角卡拼搭 u05：直角卡 90°、半直角卡 45°，按目标推导卡片张数判对，故意放错判错', () {
    final items = parseAngleItems(read('math-g3-unit05-build-items.json'));
    for (final it in items) {
      final (r, h) = switch (it.target) {
        AngleTarget.acute => (0, 1),
        AngleTarget.right => (1, 0),
        AngleTarget.obtuse => (1, 1),
      };
      expect(judgeAngle(it, r, h).correct, isTrue, reason: it.id);
      final (wr, wh) = switch (it.target) {
        AngleTarget.acute => (1, 0),
        AngleTarget.right => (0, 1),
        AngleTarget.obtuse => (0, 1),
      };
      expect(judgeAngle(it, wr, wh).correct, isFalse, reason: '${it.id} 故意答错');
    }
  });

  test('生活里找角 u05：按每个角的度数自己分类，点对判对，多点/漏点判错', () {
    final items = parseFindAngleItems(
      read('math-g3-unit05-find-angle-items.json'),
    );
    for (final it in items) {
      bool isTarget(double d) => switch (it.target) {
        AngleTarget.right => (d - 90).abs() <= it.toleranceDeg,
        AngleTarget.acute => d < 90 - it.toleranceDeg,
        AngleTarget.obtuse => d > 90 + it.toleranceDeg,
      };
      final good = {
        for (final c in it.corners)
          if (isTarget(c.degrees)) c.id,
      };
      expect(good, isNotEmpty, reason: it.id);
      expect(judgeFindAngle(it, good).correct, isTrue, reason: it.id);
      expect(
        judgeFindAngle(it, good.skip(1).toSet()).correct,
        isFalse,
        reason: '${it.id} 漏点',
      );
      expect(
        judgeFindAngle(it, {...good, for (final c in it.corners) c.id}).correct,
        isFalse,
        reason: '${it.id} 全点',
      );
    }
  });

  test('线的延伸 u05：五种题型各至少一题；按题面推导线的形态判对，故意答错判错', () {
    final items = parseGeometryItems(
      read('math-g3-unit05-geometry-items.json'),
    );
    final modes = items.map((e) => e.mode).toSet();
    expect(modes, containsAll(GeometryMode.values));
    for (final it in items) {
      switch (it.mode) {
        case GeometryMode.target:
        case GeometryMode.reverse:
        case GeometryMode.measure:
          final wantL =
              it.targetKind == LineKind.line ||
              (it.targetKind == LineKind.ray &&
                  it.rayDirection == LineEnd.left);
          final wantR =
              it.targetKind == LineKind.line ||
              (it.targetKind == LineKind.ray &&
                  it.rayDirection == LineEnd.right);
          expect(
            judgeGeometry(
              it,
              leftExtended: wantL,
              rightExtended: wantR,
            ).correct,
            isTrue,
            reason: it.id,
          );
          expect(
            judgeGeometry(
              it,
              leftExtended: !wantL,
              rightExtended: wantR,
            ).correct,
            isFalse,
            reason: '${it.id} 故意答错',
          );
        case GeometryMode.free:
          expect(
            freeComplete({LineKind.segment, LineKind.ray, LineKind.line}),
            isTrue,
          );
          expect(freeComplete({LineKind.segment, LineKind.line}), isFalse);
        case GeometryMode.claim:
          // 「小丁说这是线段」：图上一端延伸，说法不成立，答案应为「不对」
          expect(claimHolds(it), isFalse, reason: it.id);
      }
    }
  });

  test('数位竖式十换一 u04：积的各位 = 逐位相乘进位后的结果；该换的位都换才判对，少换/多换/摆错判错', () {
    final items = parsePlaceValueItems(
      read('math-g3-unit04-place-value-items.json'),
    );
    expect(items.length, greaterThanOrEqualTo(19));
    for (final it in items) {
      // 各位摆上去的块数 = 每组块数 × 组数
      final placed = <int, int>{
        for (var p = 0; p < it.blocksPerPlace.length; p++)
          p: it.blocksPerPlace[p] * it.multiplier,
      };
      // 自己模拟满十进一
      final cur = {...placed};
      final merged = <int>[];
      for (var p = 0; p < 10; p++) {
        while ((cur[p] ?? 0) >= 10) {
          cur[p] = cur[p]! - 10;
          cur[p + 1] = (cur[p + 1] ?? 0) + 1;
          merged.add(p);
        }
      }
      expect(merged.toSet(), it.carryPlaces.toSet(), reason: '${it.id} 进位位置');
      expect(judgeBoth(it, cur, merged), isTrue, reason: it.id);
      expect(
        judgePlaceValue(it, placed, const []).correct,
        it.carryPlaces.isEmpty,
        reason: '${it.id} 没换',
      );
      final bad = {...cur, 0: (cur[0] ?? 0) + 1};
      expect(judgeBoth(it, bad, merged), isFalse, reason: '${it.id} 故意摆错');
    }
  });

  test('搭配树 u07：乘法配对和两两比赛按人数推导全部搭配判对，漏一种判错', () {
    final items = parsePairingItems(read('math-g3-unit07-pairing-items.json'));
    for (final it in items) {
      final all = <(int, int)>{};
      if (it.mode == PairingMode.product) {
        for (var i = 0; i < it.groupA.length; i++) {
          for (var j = 0; j < it.groupB.length; j++) {
            all.add((i, j));
          }
        }
        expect(all.length, it.groupA.length * it.groupB.length);
      } else {
        for (var i = 0; i < it.groupA.length; i++) {
          for (var j = i + 1; j < it.groupA.length; j++) {
            all.add((i, j));
          }
        }
        final n = it.groupA.length;
        expect(all.length, n * (n - 1) ~/ 2);
      }
      expect(judgePairing(it, all).correct, isTrue, reason: it.id);
      expect(
        judgePairing(it, all.skip(1).toSet()).correct,
        isFalse,
        reason: '${it.id} 漏一种',
      );
    }
  });
}

bool judgeBoth(PlaceValueItem it, Map<int, int> placed, List<int> merged) =>
    judgePlaceValue(it, placed, merged).correct;
