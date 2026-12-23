// MA-72：学页分步演示是真操作（每点一次多显示一步）。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/learn/learn_data.dart';
import 'package:lelexue_math/learn/steps_demo.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('stepsDemoVisible 不越界', () {
    expect(stepsDemoVisible(4, 0), 0);
    expect(stepsDemoVisible(4, 2), 2);
    expect(stepsDemoVisible(4, 9), 4);
  });

  testWidgets('点一次多一步', (tester) async {
    var shown = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (c, set) => Scaffold(
            body: Column(
              children: [
                StepsDemo(steps: const ['甲', '乙'], shown: shown),
                TextButton(
                  key: const Key('t'),
                  onPressed: () => set(() => shown++),
                  child: const Text('t'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    expect(find.byKey(const Key('steps-demo-empty')), findsOneWidget);
    await tester.tap(find.byKey(const Key('t')));
    await tester.pump();
    expect(find.text('第 1 步：甲'), findsOneWidget);
    expect(find.text('第 2 步：乙'), findsNothing);
    await tester.tap(find.byKey(const Key('t')));
    await tester.pump();
    expect(find.text('第 2 步：乙'), findsOneWidget);
  });

  test('第三单元两处 steps 演示都带分步内容', () {
    final raw = File('assets/pep/g3a/learn/unit03.json').readAsStringSync();
    final demos = [
      for (final l in parseLearnUnit(raw).values)
        for (final s in l.screens)
          if (s.demoKind == 'steps') s,
    ];
    expect(demos, hasLength(2));
    expect(demos.every((s) => s.demoSteps.length >= 3), isTrue);
  });

  test('第二单元 5 处 steps 演示都带分步内容', () {
    final raw = File('assets/pep/g3a/learn/unit02.json').readAsStringSync();
    final demos = [
      for (final l in parseLearnUnit(raw).values)
        for (final s in l.screens)
          if (s.demoKind == 'steps') s,
    ];
    expect(demos, hasLength(5));
    expect(demos.every((s) => s.demoSteps.length >= 3), isTrue);
  });

  test('第七单元两处 steps 演示都带分步内容', () {
    final raw = File('assets/pep/g3a/learn/unit07.json').readAsStringSync();
    final demos = [
      for (final l in parseLearnUnit(raw).values)
        for (final s in l.screens)
          if (s.demoKind == 'steps') s,
    ];
    expect(demos, hasLength(2));
    expect(demos.every((s) => s.demoSteps.length >= 3), isTrue);
  });
}
