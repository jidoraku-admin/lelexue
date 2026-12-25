// MA-101：搭配树修好处的 golden 图（决定 0094 补充：截图 = golden）。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/pairing_judge.dart';
import 'package:lelexue_math/build/pairing_page.dart';
import 'package:material_ui/material_ui.dart';

const _path = 'assets/pep/g3a/data/math-g3-unit07-pairing-items.json';

Future<void> _pump(WidgetTester t, PairingItem item) async {
  t.view.physicalSize = const Size(900, 1400);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: PairingPracticePage(items: [item], groupSize: 1),
      ),
    ),
  );
}

Future<void> _tap(WidgetTester t, String key) async {
  await t.tap(find.byKey(Key(key)));
  await t.pump();
}

void main() {
  final items = parsePairingItems(File(_path).readAsStringSync());

  testWidgets('主食×饮料：点三下长三根枝（碗和杯，树干分枝）', (t) async {
    final item = items.firstWhere((e) => e.id == 'math.g3.v1.u07.p003');
    await _pump(t, item);
    await _tap(t, 'pairing-top-0');
    await _tap(t, 'pairing-bottom-0');
    await _tap(t, 'pairing-top-0');
    await _tap(t, 'pairing-bottom-1');
    await _tap(t, 'pairing-top-1');
    await _tap(t, 'pairing-bottom-0');
    expect(find.text('树上长出 3 根枝'), findsOneWidget);
    expect(find.byKey(const Key('pairing-branch-0-0')), findsOneWidget);
    expect(find.byKey(const Key('pairing-branch-1-0')), findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/pairing_meal_tree.png'),
    );
  });

  testWidgets('比赛场次：点两队连出三条线', (t) async {
    final item = items.firstWhere((e) => e.mode == PairingMode.roundRobin);
    await _pump(t, item);
    await _tap(t, 'pairing-team-0');
    await _tap(t, 'pairing-team-1');
    await _tap(t, 'pairing-team-0');
    await _tap(t, 'pairing-team-2');
    await _tap(t, 'pairing-team-1');
    await _tap(t, 'pairing-team-2');
    expect(find.text('已连出 3 场'), findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/pairing_round_robin_lines.png'),
    );
  });
}
