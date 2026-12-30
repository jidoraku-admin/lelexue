// MA-300 玩法通关 B 组：按题库数据里的答案，用程序走到结算页（全对一次、故意答错一次），
// 手机（360×640）与宽屏（1905×840）各一遍。只验证「能走到结算页、星级/再答对数一致」，不改任何页面。
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/line_clear_page.dart';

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
            if (ov.isNotEmpty)
              debugPrint('布局溢出（已记录）：${ov.toSet().join(" / ")}');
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
