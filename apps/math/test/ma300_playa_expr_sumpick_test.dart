// MA-300 玩法通关A组（组件测试）：运算顺序排一排、凑数框选——
// 按数据文件里的正确答案程序化走到结算页；每类各故意答错一次；360×640 与 1905×840 各跑一遍。
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/expr_judge.dart';
import 'package:lelexue_math/build/expr_page.dart';
import 'package:lelexue_math/build/sum_pick_judge.dart';
import 'package:lelexue_math/build/sum_pick_page.dart';
import 'package:material_ui/material_ui.dart';

const _data = 'assets/pep/g3a/data/';
const _sizes = [Size(360, 640), Size(1905, 840)];

Future<void> _size(WidgetTester t, Size s) async {
  t.view.physicalSize = s;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
}

/// 点一下某个 key（矮屏上先滚进可见区域）。
Future<void> _tap(WidgetTester t, String key, [String why = '']) async {
  final f = find.byKey(Key(key));
  expect(f, findsOneWidget, reason: '$key $why');
  await t.ensureVisible(f);
  await t.pump();
  await t.tap(f);
  await t.pump();
}

// ───────────────────────── 运算顺序排一排 ─────────────────────────

Future<void> _exprSolve(WidgetTester t, ExprItem it) async {
  final p = it.parens;
  if (p != null) await _tap(t, 'expr-paren-${p.start}-${p.end}');
  for (final k in it.order) {
    await _tap(t, 'expr-card-$k', it.id);
  }
  await _tap(t, 'expr-run', it.id);
}

/// 走一组（<=5 题）到结算。[wrongFirst]：第一题先把顺序摆反执行一次，看到提示后重新排。
Future<void> _exprGroup(
  WidgetTester t,
  List<ExprItem> items, {
  required bool wrongFirst,
}) async {
  await t.pumpWidget(const SizedBox()); // 卸掉上一组，避免复用旧 State
  await t.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: ExprPracticePage(items: items, groupSize: items.length),
      ),
    ),
  );
  await t.pump();
  for (var i = 0; i < items.length; i++) {
    final it = items[i];
    if (wrongFirst && i == 0) {
      expect(it.order.length > 1, isTrue, reason: '第一题至少两步才能摆反');
      final p = it.parens;
      if (p != null) await _tap(t, 'expr-paren-${p.start}-${p.end}');
      for (final k in it.order.reversed) {
        await _tap(t, 'expr-card-$k');
      }
      await _tap(t, 'expr-run');
      expect(
        find.byKey(const Key('expr-next')),
        findsNothing,
        reason: '摆反不该通过',
      );
      expect(find.byKey(const Key('expr-feedback')), findsOneWidget);
      await _tap(t, 'expr-reset');
      await t.pumpAndSettle();
    }
    await _exprSolve(t, it);
    expect(find.byKey(const Key('expr-next')), findsOneWidget, reason: it.id);
    await _tap(t, 'expr-next');
  }
  expect(find.byKey(const Key('expr-summary')), findsOneWidget);
}

// ───────────────────────── 凑数框选 ─────────────────────────

const _sumFiles = {
  'u2': 'math-g3-unit02-sum-pick-items.json',
  'u3': 'math-g3-unit03-sum-pick-items.json',
  'u4': 'math-g3-unit04-sum-pick-items.json',
  'u6': 'math-g3-unit06-sum-pick-items.json',
  'u7': 'math-g3-unit07-sum-pick-items.json',
};

Future<void> _sumWalk(
  WidgetTester t,
  String file, {
  required bool wrongFirst,
  bool dragFirst = false,
}) async {
  final src = File('$_data$file').readAsStringSync();
  final items = parseSumPickItems(src);
  final sols = [
    for (final i in (jsonDecode(src) as Map)['items'] as List)
      [
        for (final r in i['solution'] as List)
          [for (final n in r as List) n as int],
      ],
  ];
  await t.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SumPickPracticePage(
          items: items,
          groupSize: items.length,
          playSound: false,
        ),
      ),
    ),
  );
  await t.pump();
  for (var i = 0; i < items.length; i++) {
    if (wrongFirst && i == 0) {
      // 单格不成组：应给提示、不消掉。
      final c = find.byKey(const Key('sum-pick-cell-0-0'));
      await t.ensureVisible(c);
      await t.tap(c);
      await t.pump();
      await t.tap(c);
      await t.pump();
      expect(find.byKey(const Key('sum-pick-feedback')), findsOneWidget);
      expect(find.byKey(const Key('sum-pick-next')), findsNothing);
    }
    for (final s in sols[i]) {
      if (find.byKey(const Key('sum-pick-next')).evaluate().isNotEmpty) break;
      final a = find.byKey(Key('sum-pick-cell-${s[0]}-${s[1]}'));
      final b = find.byKey(Key('sum-pick-cell-${s[2]}-${s[3]}'));
      await t.ensureVisible(a);
      await t.pump();
      if (dragFirst && i == 0 && s == sols[i].first) {
        // 真滑动框选（按下—移动—抬起）。
        final from = t.getCenter(a);
        final to = t.getCenter(b);
        await t.dragFrom(from, to - from);
        await t.pump();
      } else {
        await t.tap(a);
        await t.pump();
        await t.tap(b);
        await t.pump();
      }
    }
    expect(
      find.byKey(const Key('sum-pick-next')),
      findsOneWidget,
      reason: '${items[i].id} 按 solution 框完应出现「下一关」',
    );
    await _tap(t, 'sum-pick-next');
  }
  expect(find.byKey(const Key('sum-pick-summary')), findsOneWidget);
}

void main() {
  for (final size in _sizes) {
    final tag = '${size.width.toInt()}×${size.height.toInt()}';

    testWidgets('运算顺序排一排 $tag：36 题按数据答案走完每组到结算', (t) async {
      await _size(t, size);
      final all = parseExprItems(
        File('${_data}math-g3-unit02-expr-items.json').readAsStringSync(),
      );
      expect(all.length, 36);
      for (var i = 0; i < all.length; i += 5) {
        final g = all.sublist(i, i + 5 > all.length ? all.length : i + 5);
        await _exprGroup(t, g, wrongFirst: false);
      }
      expect(t.takeException(), isNull);
    });

    testWidgets('运算顺序排一排 $tag：每组第一题故意摆反一次，提示后重排仍能到结算', (t) async {
      await _size(t, size);
      final all = parseExprItems(
        File('${_data}math-g3-unit02-expr-items.json').readAsStringSync(),
      );
      for (var i = 0; i < all.length; i += 5) {
        final g = all.sublist(i, i + 5 > all.length ? all.length : i + 5);
        if (g.first.order.length < 2) continue;
        await _exprGroup(t, g, wrongFirst: true);
        // 答错一题：结算应显示「一次答对」少一题。
        expect(
          find.textContaining('一次答对 ${g.length - 1} / ${g.length} 题'),
          findsOneWidget,
          reason: '第 ${i ~/ 5 + 1} 组',
        );
      }
      expect(t.takeException(), isNull);
    });

    for (final e in _sumFiles.entries) {
      testWidgets('凑数框选 $tag ${e.key}：按 solution 框完每关到结算', (t) async {
        await _size(t, size);
        await _sumWalk(t, e.value, wrongFirst: false);
        expect(find.textContaining('一次答对'), findsWidgets);
        expect(t.takeException(), isNull);
      });
    }

    testWidgets('凑数框选 $tag：故意框错一次（单格）+ 真滑动框选，仍到结算', (t) async {
      await _size(t, size);
      await _sumWalk(t, _sumFiles['u3']!, wrongFirst: true, dragFirst: true);
      expect(t.takeException(), isNull);
    });
  }
}
