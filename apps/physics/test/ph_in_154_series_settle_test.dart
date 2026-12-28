// PH-IN-154：系列页（熔化/平面镜/折射/直线传播）打到结束 → 统一结算页 → 上报一次。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'support/mirror_try.dart';
import 'package:lelexue_physics/ch03_melting_observation.dart';
import 'package:lelexue_physics/ch03_melting_series_page.dart';
import 'package:lelexue_physics/ch04_mirror_image_observation.dart';
import 'package:lelexue_physics/ch04_mirror_image_series_page.dart';
import 'package:lelexue_physics/ch04_refraction_series_page.dart';
import 'package:lelexue_physics/ch04_straight_light_observation.dart';
import 'package:lelexue_physics/ch04_straight_light_series_page.dart';
import 'package:lelexue_physics/core/settle_scope.dart';
import 'package:lelexue_physics/physics_settlement.dart';
import 'package:material_ui/material_ui.dart';

import 'support/settlement_expect.dart';

String _data(String name) =>
    File('assets/pep/g8a/data/$name.json').readAsStringSync();

Widget _scoped(List<int> calls, Widget child) => MaterialApp(
  home: PhysicsSettleScope(onSettled: (r) => calls.add(r.length), child: child),
);

void _expectReportedOnce(List<int> calls) {
  expect(find.byType(PhysicsSettlement), findsOneWidget);
  expectSettlementShown();
  expect(calls, hasLength(1), reason: '到结算页后应上报恰好一次');
  expect(calls.single, greaterThan(0));
}

void main() {
  testWidgets('熔化系列页：预测 3 条曲线 + 答题后上报', (tester) async {
    tester.view.physicalSize = const Size(900, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final calls = <int>[];
    final src = _data('ch03-melting-observation');
    final qs = parseMeltQuestions(src);
    await tester.pumpWidget(_scoped(calls, Ch03MeltingSeriesPage(source: src)));
    expect(calls, isEmpty);
    for (final a in ['plateau', 'rising', 'plateau']) {
      await tester.tap(find.byKey(Key('melt-predict-$a')));
      await tester.pump();
      for (var i = 0; i < 10; i++) {
        await tester.tap(find.byKey(const Key('melt-record')));
        await tester.pump();
        await tester.tap(find.byKey(const Key('melt-step')));
        await tester.pump();
      }
      await tester.tap(find.byKey(const Key('melt-record')));
      await tester.pump();
      await tester.ensureVisible(find.byKey(const Key('melt-compare')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('melt-compare')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('melt-series-next')));
      await tester.pump();
    }
    for (final q in qs) {
      await tester.tap(find.byKey(Key('melt-q-option-${q.correctIndex}')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('melt-series-next')));
      await tester.pump();
    }
    _expectReportedOnce(calls);
  });

  testWidgets('平面镜系列页：预测对照后答题上报', (tester) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final calls = <int>[];
    final src = _data('ch04-observation-mirror-image');
    final data = parseMirrorData(src);
    await tester.pumpWidget(
      _scoped(calls, Ch04MirrorImageSeriesPage(source: src)),
    );
    await tester.tap(find.byKey(const Key('mirror-guess-10')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('mirror-set-10')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('mirror-set-20')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('mirror-compare')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('mirror-series-start')));
    await tester.pump();
    for (final q in data.questions) {
      await mirrorAnswer(tester, q, q.answer);
      await tester.ensureVisible(find.byKey(const Key('mirror-series-next')));
    await tester.tap(find.byKey(const Key('mirror-series-next')));
      await tester.pump();
    }
    _expectReportedOnce(calls);
  });

  testWidgets('折射系列页：预测加拼光路后上报', (tester) async {
    tester.view.physicalSize = const Size(900, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final calls = <int>[];
    await tester.pumpWidget(
      _scoped(
        calls,
        Ch04RefractionSeriesPage(source: _data('ch04-observation-refraction')),
      ),
    );
    for (var i = 0; i < 2; i++) {
      await tester.tap(find.text('向法线偏折').first);
      await tester.pump();
      await tester.tap(find.byKey(const Key('refr-next')));
      await tester.pump();
    }
    for (var i = 0; i < 2; i++) {
      for (final (part, slot) in [
        ('p-incident', 'incident'),
        ('p-normal', 'normal'),
        (i == 0 ? 'p-away' : 'p-toward', 'refracted'),
        if (i == 0) ('p-apparent', 'apparent'),
      ]) {
        await tester.tap(find.byKey(ValueKey('part-$part')));
        await tester.pump();
        await tester.tap(find.byKey(ValueKey('slot-$slot')));
        await tester.pump();
      }
      await tester.tap(find.text('检查'));
      await tester.pump();
      await tester.tap(find.byKey(const Key('refr-build-next')));
      await tester.pump();
    }
    _expectReportedOnce(calls);
  });

  testWidgets('直线传播系列页：5 题打完上报', (tester) async {
    final calls = <int>[];
    final src = _data('ch04-straight-light-observation');
    final scenarios = parseLightScenarios(src);
    await tester.pumpWidget(
      _scoped(calls, Ch04StraightLightSeriesPage(source: src)),
    );
    for (final sc in scenarios) {
      await tester.tap(
        find.byKey(Key('light-predict-${sc.spotAppears ? 'appears' : 'none'}')),
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('light-level-0')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('light-level-1')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('light-compare')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('light-series-next')));
      await tester.pump();
    }
    _expectReportedOnce(calls);
  });
}
