// MA-199：分数条工坊——每种玩法在 360×640、390×844 两种屏宽完整玩到结算页，
// 读屏语义点按也能玩（不依赖指针抬手），底栏按钮和分数条都在屏内。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/fraction_ops_judge.dart';
import 'package:lelexue_math/build/fraction_ops_page.dart';
import 'package:material_ui/material_ui.dart';

const _path = 'assets/pep/g3a/data/math-g3-unit06-fraction-ops-items.json';

List<FractionOpsItem> _group(int g) =>
    parseFractionOpsItems(File(_path).readAsStringSync())
        .sublist(g * 5, g * 5 + 5);

Future<void> _tap(WidgetTester t, String key) async {
  await t.tap(find.byKey(Key(key)));
  await t.pump();
}

/// 用点按把当前这一题做对。
Future<void> _solve(WidgetTester t, FractionOpsItem it) async {
  switch (it.mode) {
    case FractionOpsMode.add:
    case FractionOpsMode.fillWhole:
      for (var i = it.startShaded; i < it.targetShaded; i++) {
        await _tap(t, 'fops-result-cell-$i');
      }
    case FractionOpsMode.sub:
      for (var i = 0; i < it.b; i++) {
        await _tap(t, 'fops-result-cell-$i');
      }
    case FractionOpsMode.order:
      for (final i in it.orderAnswer) {
        await _tap(t, 'fops-order-bar-$i');
      }
    case FractionOpsMode.verify:
      if (it.verifySub) {
        for (var i = 0; i < it.b; i++) {
          await _tap(t, 'fops-result-cell-$i');
        }
      } else {
        for (var i = 0; i < it.targetShaded; i++) {
          await _tap(t, 'fops-result-cell-$i');
        }
      }
      await _tap(
        t,
        it.claimCorrect ? 'fops-verify-right' : 'fops-verify-wrong',
      );
    case FractionOpsMode.compare:
      fail('MA-107③：不再使用三选一');
  }
}

void _inScreen(WidgetTester t, Finder f, Size s, String what) {
  final r = t.getRect(f);
  expect(r.left, greaterThanOrEqualTo(0), reason: '$what 左侧出屏 $r');
  expect(r.right, lessThanOrEqualTo(s.width), reason: '$what 右侧出屏 $r');
  expect(r.top, greaterThanOrEqualTo(0), reason: '$what 顶部出屏 $r');
  expect(r.bottom, lessThanOrEqualTo(s.height), reason: '$what 底部出屏 $r');
}

void main() {
  for (final s in const [Size(360, 640), Size(390, 844)]) {
    for (final g in [0, 1]) {
      testWidgets(
        '${s.width.toInt()}×${s.height.toInt()}：第 ${g + 1} 组 5 题逐题玩到结算页，'
        '「摆好了」/「下一题」始终在屏内',
        (t) async {
          t.view.physicalSize = s;
          t.view.devicePixelRatio = 1;
          addTearDown(t.view.reset);
          final items = _group(g);
          await t.pumpWidget(
            MaterialApp(
              home: Scaffold(body: FractionOpsPracticePage(items: items)),
            ),
          );
          for (final it in items) {
            _inScreen(
              t,
              find.byKey(const Key('fops-check')),
              s,
              '${it.id} 摆好了',
            );
            expect(find.byKey(const Key('fops-prompt')), findsOneWidget);
            await _solve(t, it);
            _inScreen(
              t,
              find.byKey(const Key('fops-check')),
              s,
              '${it.id} 摆好了',
            );
            await _tap(t, 'fops-check');
            expect(t.takeException(), isNull, reason: it.id);
            expect(
              find.byKey(const Key('fops-next')),
              findsOneWidget,
              reason: it.id,
            );
            _inScreen(t, find.byKey(const Key('fops-next')), s, '${it.id} 下一题');
            await _tap(t, 'fops-next');
          }
          expect(find.byKey(const Key('fops-prompt')), findsNothing);
          expect(find.byKey(const Key('math-settlement-next')), findsNothing);
          expect(find.textContaining('5'), findsWidgets, reason: '结算页');
          expect(t.takeException(), isNull);
        },
      );
    }
  }

  testWidgets('读屏语义点按：拼成 1、排大小、验算都不用指针也能玩对', (t) async {
    final h = t.ensureSemantics();
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final items = _group(0);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(body: FractionOpsPracticePage(items: items)),
      ),
    );
    // 跳到第 3 题（拼成 1）：用语义点第 4～8 格。
    for (final it in items.take(2)) {
      await _solve(t, it);
      await _tap(t, 'fops-check');
      await _tap(t, 'fops-next');
    }
    // 8 格的条，已涂 3 格，用语义点第 4～8 格（读屏念「第 N 格，空」）。
    for (var n = 4; n <= 8; n++) {
      t.semantics.tap(find.semantics.byLabel('第 $n 格，空'));
      await t.pump();
    }
    expect(find.byKey(const Key('fops-whole-one')), findsOneWidget);
    await _tap(t, 'fops-check'); // 共享按钮自带点按，不是本玩法的格子
    expect(find.byKey(const Key('fops-next')), findsOneWidget);
    await _tap(t, 'fops-next');
    // 排大小：读屏念「分数条 N，涂了 x 格，共 6 格」，按份数从少到多点。
    expect(find.semantics.byLabel('分数条 2，涂了 2 格，共 6 格'), findsOneWidget);
    for (final label in const [
      '分数条 2，涂了 2 格，共 6 格',
      '分数条 3，涂了 3 格，共 6 格',
      '分数条 1，涂了 5 格，共 6 格',
    ]) {
      t.semantics.tap(find.semantics.byLabel(label));
      await t.pump();
    }
    expect(find.semantics.byLabel('第 1 位，已放，点一下取回'), findsOneWidget);
    await _tap(t, 'fops-check'); // 共享按钮自带点按，不是本玩法的格子
    expect(find.byKey(const Key('fops-next')), findsOneWidget);
    await _tap(t, 'fops-next');
    // 验算：涂 3 格，点「她的答案不对」。
    for (var n = 1; n <= 3; n++) {
      t.semantics.tap(find.semantics.byLabel('第 $n 格，空'));
      await t.pump();
    }
    await _tap(t, 'fops-verify-wrong');
    await _tap(t, 'fops-check'); // 共享按钮自带点按，不是本玩法的格子
    expect(find.byKey(const Key('fops-next')), findsOneWidget);
    h.dispose();
  });

  testWidgets('界面刷新不依赖指针抬手：只用语义点按涂格子，「现在涂了」立刻更新', (t) async {
    final h = t.ensureSemantics();
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(body: FractionOpsPracticePage(items: _group(0))),
      ),
    );
    expect(find.text('现在涂了 0 份'), findsOneWidget);
    t.semantics.tap(find.semantics.byLabel('第 1 格，空'));
    await t.pump();
    expect(find.text('现在涂了 1 份'), findsOneWidget);
    h.dispose();
  });

  testWidgets('12 格的条在 360 宽也一整条放得下', (t) async {
    t.view.physicalSize = const Size(360, 640);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final it = parseFractionOpsItems(
      '{"items":[{"id":"w","itemType":"math.build","variant":"fraction_add_same",'
      '"knowledgePoint":"math.g3.v1.u06.k006","prompt":"p","denominator":12,"a":5,"b":4}]}',
    ).single;
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(body: FractionOpsPracticePage(items: [it])),
      ),
    );
    _inScreen(
      t,
      find.byKey(const Key('fops-result-strip')),
      const Size(360, 640),
      '结果条',
    );
    expect(t.takeException(), isNull);
  });
}
