// PH-IN-154：观察页与工坊打到结束 → 统一结算页 → 上报一次。
// 工坊完整流程含多步拖拽拼装，无法稳定自动通关；这里用其「完成视图」（页面走到结尾时挂的就是它）
// 加假输入驱动，断言包上 PhysicsSettleScope 后上报恰好一次。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/ch01_observation.dart';
import 'package:lelexue_physics/ch01_observation_page.dart';
import 'package:lelexue_physics/ch02_workshop_soundproof.dart';
import 'package:lelexue_physics/ch02_workshop_soundproof_page.dart';
import 'package:lelexue_physics/ch03_workshop_kitchen.dart';
import 'package:lelexue_physics/ch03_workshop_kitchen_page.dart';
import 'package:lelexue_physics/ch05_workshop_telescope.dart';
import 'package:lelexue_physics/ch05_workshop_telescope_page.dart';
import 'package:lelexue_physics/core/settle_scope.dart';
import 'package:lelexue_physics/physics_settlement.dart';
import 'package:material_ui/material_ui.dart';

import 'support/settlement_expect.dart';

String _data(String n) =>
    File('assets/pep/g8a/data/$n.json').readAsStringSync();

Future<List<int>> _mount(
  WidgetTester tester,
  Widget child, {
  bool bare = false,
}) async {
  tester.view.physicalSize = const Size(900, 4000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final calls = <int>[];
  await tester.pumpWidget(
    MaterialApp(
      home: PhysicsSettleScope(
        onSettled: (r) => calls.add(r.length),
        child: bare
            ? child
            : Scaffold(body: SingleChildScrollView(child: child)),
      ),
    ),
  );
  await tester.pump();
  return calls;
}

void _expectOnce(List<int> calls) {
  expectSettlementShown();
  expect(find.byType(PhysicsSettlement), findsOneWidget);
  expect(calls, hasLength(1), reason: '到结算页后应上报恰好一次');
  expect(calls.single, greaterThan(0));
}

void main() {
  testWidgets('第一章观察页：预测 + 看末档 + 对照后上报', (tester) async {
    final src = _data('ch01_observation');
    final s = parseObservationScenarios(src).first;
    final ui = parseObservationUi(src);
    final calls = await _mount(
      tester,
      Ch01ObservationPage(scenario: s, ui: ui),
      bare: true,
    );
    expect(calls, isEmpty);
    await tester.tap(find.byKey(Key('obs-predict-${s.correctTrend.name}')));
    await tester.pump();
    await tester.ensureVisible(find.byKey(const Key('obs-sim-play')));
    await tester.tap(find.byKey(const Key('obs-sim-play')));
    await tester.pump();
    final slider = tester.widget<Slider>(find.byKey(const Key('obs-slider')));
    slider.onChanged!((s.trials.length - 1).toDouble());
    await tester.pump();
    await tester.tap(find.byKey(const Key('obs-sim-play')));
    await tester.pump();
    await tester.ensureVisible(find.byKey(const Key('obs-compare')));
    await tester.tap(find.byKey(const Key('obs-compare')));
    await tester.pump();
    await tester.pump();
    _expectOnce(calls);
  });

  testWidgets('隔音工坊完成视图上报', (tester) async {
    final d = parseSoundproofData(_data('ch02-workshop-soundproof'));
    final calls = await _mount(
      tester,
      Ch02WorkshopDoneView(data: d, predictionOk: true, attempt: 1),
    );
    _expectOnce(calls);
  });

  testWidgets('厨房工坊完成视图上报', (tester) async {
    final d = parseKitchenData(_data('ch03-workshop-kitchen'));
    final calls = await _mount(
      tester,
      Ch03WorkshopDoneView(data: d, predictionOk: false, attempt: 3),
    );
    _expectOnce(calls);
  });

  testWidgets('望远镜工坊完成视图上报', (tester) async {
    final d = parseTelescopeData(_data('ch05-workshop-telescope'));
    final calls = await _mount(
      tester,
      Ch05WorkshopDoneView(data: d, predictionOk: true, attempt: 2),
    );
    _expectOnce(calls);
  });
}
