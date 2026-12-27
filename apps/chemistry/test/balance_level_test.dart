import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/pour_sort_model.dart';
import 'package:lelexue_chemistry/scoring/chemistry_scoring.dart';
import 'package:lelexue_chemistry/slices/pour_sort/balance_level_page.dart';
import 'package:shared/core/core.dart';

PourLevel _level() => parsePourLevels(
  File(
    'assets/rj/g9a/data/chemistry_pour_sort_u4_7.json',
  ).readAsStringSync(),
).firstWhere((l) => l.id == 'ps4-u05-k006-l2');

// 每个方程式的最简系数（与 JSON 里的顺序一致）。
const _answers = <List<int>>[
  [1, 1, 1],
  [2, 1, 2],
  [2, 1, 2],
  [2, 2, 1],
  [3, 2, 1],
  [4, 3, 2],
];

Future<void> _pump(WidgetTester t) async {
  t.view.physicalSize = const Size(390, 844);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    MaterialApp(
      home: BalanceLevelPage(
        scoring: ChemistryScoring(
          userId: UserId('u'),
          reviewInterval: const Duration(days: 3),
        ),
        level: _level(),
      ),
    ),
  );
}

Future<void> _bump(WidgetTester t, int s, int times) async {
  for (var i = 0; i < times; i++) {
    await t.tap(find.byKey(Key('bal-plus-$s')));
    await t.pump();
  }
}

void main() {
  test('配平关卡数据：mode=balance，六个方程式都带 eq，系数答案原子守恒', () {
    final l = _level();
    expect(l.mode, 'balance');
    expect(l.items.length, 6);
    for (var k = 0; k < l.items.length; k++) {
      final eq = l.items[k].eq!;
      final c = _answers[k];
      final left = balanceCount(eq.left, c, 0);
      final right = balanceCount(eq.right, c, eq.left.length);
      expect(left, right, reason: l.items[k].label);
    }
  });

  testWidgets('没配平时下一个按钮不可点，提示只说哪种原子不相等', (t) async {
    await _pump(t);
    // 第一个 C + O₂ → CO₂ 本来就平。
    expect(find.textContaining('本来就平了'), findsOneWidget);
    await t.tap(find.byKey(const Key('bal-next')));
    await t.pump();
    // 第二个 H₂ + O₂ → H₂O：氧原子左 2 右 1。
    expect(find.textContaining('氧原子 左 2 个、右 1 个'), findsOneWidget);
    expect(
      t.widget<FilledButton>(find.byKey(const Key('bal-next'))).onPressed,
      isNull,
    );
    // 只调水的系数到 2：氧平了、氢不平。
    await _bump(t, 2, 1);
    expect(find.textContaining('氢原子 左 2 个、右 4 个'), findsOneWidget);
  });

  testWidgets('配平但系数能约简时不放行', (t) async {
    await _pump(t);
    await t.tap(find.byKey(const Key('bal-next')));
    await t.pump();
    await _bump(t, 0, 3); // 4,1,1 → 再调成 4,2,4
    await _bump(t, 1, 1);
    await _bump(t, 2, 3);
    expect(find.textContaining('还能约成更小的整数'), findsOneWidget);
    expect(
      t.widget<FilledButton>(find.byKey(const Key('bal-next'))).onPressed,
      isNull,
    );
  });

  testWidgets('六个方程式配完走到结算页；用提示的那题不算第一次就对', (t) async {
    await _pump(t);
    for (var k = 0; k < _answers.length; k++) {
      if (k == 1) {
        await t.tap(find.byKey(const Key('bal-hint')));
        await t.pump();
        expect(find.byKey(const Key('bal-hint-text')), findsOneWidget);
      }
      for (var s = 0; s < _answers[k].length; s++) {
        await _bump(t, s, _answers[k][s] - 1);
      }
      expect(find.textContaining('✓'), findsOneWidget, reason: 'k=$k');
      if (k == 2) {
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('goldens/balance_level_solved.png'),
        );
      }
      await t.tap(find.byKey(const Key('bal-next')));
      await t.pump();
    }
    expect(find.byKey(const Key('chem-settlement')), findsOneWidget);
  });

  testWidgets('天平随原子个数倾斜（golden：H₂+O₂→H₂O 调到一半）', (t) async {
    await _pump(t);
    await t.tap(find.byKey(const Key('bal-next')));
    await t.pump();
    await _bump(t, 0, 1); // 2,1,1：氢左 4 右 2，天平往左倾
    await t.pump();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/balance_level_half.png'),
    );
  });
}
