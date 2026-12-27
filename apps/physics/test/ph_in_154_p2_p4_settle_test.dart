// PH-IN-154：P2 速度页、P4 选择参照物页、P4 拖小旗页打到结算页，并经 PhysicsSettleScope 上报恰好一次。
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/core/settle_scope.dart';
import 'package:lelexue_physics/p2_speed_page.dart';
import 'package:lelexue_physics/p4_frame_drag_page.dart';
import 'package:lelexue_physics/p4_frame_page.dart';
import 'package:lelexue_physics/physics_settlement.dart';
import 'package:material_ui/material_ui.dart';

import 'support/ch01_fixture.dart';
import 'support/p2_measure.dart';

Future<List<int>> _mount(WidgetTester t, Widget page) async {
  await t.binding.setSurfaceSize(const Size(390, 1800));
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
  await t.pump();
  expect(calls, isEmpty);
  return calls;
}

void _expectReportedOnce(List<int> calls) {
  expect(find.byType(PhysicsSettlement), findsOneWidget);
  expect(calls, hasLength(1), reason: '到结算页后应上报恰好一次');
  expect(calls.single, greaterThan(0));
}

void main() {
  testWidgets('P2 速度页：量完答完后上报', (t) async {
    final calls = await _mount(
      t,
      P2SpeedPage(questions: p2SpeedQuestions, texts: ch01.p2Texts),
    );
    for (final q in p2SpeedQuestions) {
      await measureP2(t);
      await t.enterText(
        find.byKey(const Key('p2-answer')),
        '${q.trueSpeedMps.toStringAsPrecision(6)} m/s',
      );
      await t.tap(find.text('确认'));
      await t.pump();
      await t.tap(find.text('下一题'));
      await t.pump();
    }
    _expectReportedOnce(calls);
  });

  testWidgets('P4 选择参照物页：答完后上报', (t) async {
    final calls = await _mount(
      t,
      P4FramePage(questions: p4FrameQuestions, source: p4PageSource),
    );
    for (final q in p4FrameQuestions) {
      await t.tap(find.byKey(Key('p4-option-${q.correctIndex}')));
      await t.pump();
      await t.tap(
        find.text('下一题').evaluate().isNotEmpty
            ? find.text('下一题')
            : find.text('完成'),
      );
      await t.pump();
    }
    _expectReportedOnce(calls);
  });

  testWidgets('P4 拖小旗页：全部点对后上报', (t) async {
    final src = File('assets/pep/g8a/data/ch01_p4_frame_drag.json')
        .readAsStringSync();
    final d = parseP4DragData(src);
    final calls = await _mount(t, P4FrameDragPage(source: src));
    for (final s in d.scenes) {
      final ok = List.generate(s.objects.length, s.judge).indexOf(true);
      await t.ensureVisible(find.byKey(Key('p4d-obj-$ok')));
      await t.tap(find.byKey(Key('p4d-obj-$ok')));
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      await t.ensureVisible(find.byKey(const Key('p4d-next')));
      await t.tap(find.byKey(const Key('p4d-next')));
      await t.pump();
    }
    _expectReportedOnce(calls);
  });
}
