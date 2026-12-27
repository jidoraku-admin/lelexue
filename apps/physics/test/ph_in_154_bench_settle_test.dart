// PH-IN-154：概念操作台族（透镜台、温度计、调色台、测密度）打到结算页，
// 并经 PhysicsSettleScope 上报恰好一次（出口与 entry.dart 的 _gameSettled 相同）。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/concept_ops/color_bench_page.dart';
import 'package:lelexue_physics/concept_ops/density_lab_page.dart';
import 'package:lelexue_physics/concept_ops/lens_bench_page.dart';
import 'package:lelexue_physics/concept_ops/thermo_bench_page.dart';
import 'package:lelexue_physics/core/settle_scope.dart';
import 'package:lelexue_physics/physics_settlement.dart';
import 'package:material_ui/material_ui.dart';

import 'support/settlement_expect.dart';

String _data(String n) => File('assets/pep/g8a/data/$n').readAsStringSync();

Future<List<int>> _mount(WidgetTester t, Widget page) async {
  await t.binding.setSurfaceSize(const Size(390, 2000));
  addTearDown(() => t.binding.setSurfaceSize(null));
  final calls = <int>[];
  await t.pumpWidget(
    MaterialApp(
      home: PhysicsSettleScope(
        onSettled: (r) => calls.add(r.length),
        child: page,
      ),
    ),
  );
  expect(calls, isEmpty);
  return calls;
}

void _expectReportedOnce(List<int> calls) {
  expect(find.byType(PhysicsSettlement), findsOneWidget);
  expectSettlementShown();
  expect(calls, hasLength(1), reason: '到结算页后应上报恰好一次');
  expect(calls.single, greaterThan(0));
}

void main() {
  testWidgets('透镜实验台：放对全部题后上报', (t) async {
    final d = LensBenchData.parse(_data('lensbench-ch05.json'));
    final calls = await _mount(t, LensBenchPage(data: d));
    for (final task in d.tasks) {
      await t.tap(find.byKey(Key('lensbench-card-${task.answer}')));
      await t.pump();
      await t.tap(find.byKey(const Key('lensbench-check')));
      await t.pump();
      await t.tap(find.byKey(const Key('lensbench-next')));
      await t.pump();
    }
    await t.pump();
    _expectReportedOnce(calls);
  });

  testWidgets('温度计台：走完全部步骤后上报', (t) async {
    final d = ThermoBenchData.parse(_data('thermobench-ch03.json'));
    final calls = await _mount(t, ThermoBenchPage(data: d));
    final slider = find.byKey(const Key('thermo-slider'));
    for (final task in d.tasks) {
      if (task.kind == 'temp') {
        final rect = t.getRect(slider);
        final frac = ((task.lo + task.hi) / 2 - d.min) / (d.max - d.min);
        await t.tapAt(
          Offset(rect.left + 24 + (rect.width - 48) * frac, rect.center.dy),
        );
        await t.pump();
      } else {
        await t.tap(find.byKey(Key('thermo-pos-${task.answer}')));
        await t.pump();
      }
      await t.tap(find.byKey(const Key('thermo-check')));
      await t.pump();
      await t.tap(find.byKey(const Key('thermo-next')));
      await t.pump();
    }
    await t.pump();
    _expectReportedOnce(calls);
  });

  testWidgets('调色台：棱镜与调色题做完后上报', (t) async {
    final d = ColorBenchData.parse(_data('colorbench-ch04.json'));
    final calls = await _mount(t, ColorBenchPage(data: d));
    for (final task in d.tasks) {
      if (task.kind == 'prism') {
        await t.tap(find.byKey(const Key('colorbench-prism')));
      } else {
        for (final id in task.target) {
          await t.tap(find.byKey(Key('colorbench-lamp-$id')));
        }
      }
      await t.pump();
      await t.tap(find.byKey(const Key('colorbench-check')));
      await t.pump();
      await t.tap(find.byKey(const Key('colorbench-next')));
      await t.pump();
    }
    await t.pump();
    _expectReportedOnce(calls);
  });

  testWidgets('测密度台：排步骤、读数、答题后上报', (t) async {
    final d = DensityLabData.parse(_data('densitylab-ch06.json'));
    final calls = await _mount(t, DensityLabPage(data: d));
    for (final s in ['s1', 's2', 's3', 's4', 's5']) {
      await t.tap(find.byKey(ValueKey('part-$s')));
      await t.pump();
      await t.tap(find.byKey(ValueKey('slot-$s')));
      await t.pump();
    }
    await t.tap(find.text('检查'));
    await t.pump();
    for (final q in d.questions) {
      await t.tap(find.text(q.options[q.answer]));
      await t.pump();
      await t.tap(find.byKey(const Key('densitylab-next')));
      await t.pump();
    }
    await t.pump();
    _expectReportedOnce(calls);
  });
}
