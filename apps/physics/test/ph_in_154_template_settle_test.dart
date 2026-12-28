// PH-IN-154（续）：模板族 t1（测速场、相框窗）、t2（光路台、摄影棚）、t4（热控曲线、状态传送带）、
// t6（称量台）逐个打到结束 → 出现统一结算页 → PhysicsSettleScope 收到上报回调恰好一次。
// 玩法驱动沿用各页既有的通关输入（见 test/templates/settlement_smoke*_test.dart）。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/core/settle_scope.dart';
import 'package:lelexue_physics/physics_settlement.dart';
import 'package:lelexue_physics/templates/t1_param/frame_window_page.dart';
import 'package:lelexue_physics/templates/t1_param/speed_track_page.dart';
import 'package:lelexue_physics/templates/t2_light/camera_studio_page.dart';
import 'package:lelexue_physics/templates/t2_light/t2_light_page.dart';
import 'package:lelexue_physics/templates/t4_curve/state_conveyor_page.dart';
import 'package:lelexue_physics/templates/t4_curve/t4_curve_page.dart';
import 'package:lelexue_physics/templates/t6_weigh/t6_weigh_page.dart';
import 'package:material_ui/material_ui.dart';

import 'support/settlement_expect.dart';

String _data(String name) =>
    File('assets/pep/g8a/data/$name.json').readAsStringSync();

Widget _scoped(List<int> calls, Widget child) => MaterialApp(
  home: PhysicsSettleScope(onSettled: (r) => calls.add(r.length), child: child),
);

Future<void> _tap(WidgetTester t, String key) async {
  final f = find.byKey(Key(key));
  await t.ensureVisible(f);
  await t.tap(f);
  await t.pump();
}

void _expectReportedOnce(List<int> calls) {
  expect(find.byType(PhysicsSettlement), findsOneWidget);
  expectSettlementShown();
  expect(calls, hasLength(1), reason: '到结算页后应上报恰好一次');
  expect(calls.single, greaterThan(0));
}

void main() {
  Future<void> setUpSize(WidgetTester t) async {
    await t.binding.setSurfaceSize(const Size(390, 3000));
    addTearDown(() => t.binding.setSurfaceSize(null));
  }

  testWidgets('t1 测速场：答对到结算页并上报', (t) async {
    await setUpSize(t);
    final calls = <int>[];
    await t.pumpWidget(
      _scoped(
        calls,
        SpeedTrackPage(source: _data('speed_track'), sceneId: 'track-b1'),
      ),
    );
    expect(calls, isEmpty);
    await t.drag(find.byKey(const Key('st-track')), const Offset(200, 0));
    await t.pump();
    await t.enterText(find.byKey(const Key('st-input')), '2');
    await _tap(t, 'st-submit');
    await _tap(t, 'st-next');
    _expectReportedOnce(calls);
  });

  testWidgets('t1 测速场：最后一个测准后按钮写「看结算」，点后出结算', (t) async {
    await setUpSize(t);
    await t.pumpWidget(
      _scoped(
        <int>[],
        SpeedTrackPage(source: _data('speed_track'), sceneId: 'track-b1'),
      ),
    );
    await t.drag(find.byKey(const Key('st-track')), const Offset(200, 0));
    await t.pump();
    await t.enterText(find.byKey(const Key('st-input')), '2');
    await _tap(t, 'st-submit');
    expect(find.text('测完了，看结算'), findsOneWidget);
    expect(find.text('再来一个'), findsNothing);
    await _tap(t, 'st-next');
    expect(find.byKey(const Key('st-settlement')), findsOneWidget);
  });

  testWidgets('t1 相框窗：选对参照物到结算页并上报', (t) async {
    await setUpSize(t);
    final calls = <int>[];
    await t.pumpWidget(
      _scoped(
        calls,
        FrameWindowPage(source: _data('frame_window'), sceneId: 'luggage'),
      ),
    );
    await _tap(t, 'fw-ref-carriage');
    await _tap(t, 'fw-submit');
    await _tap(t, 'fw-next');
    _expectReportedOnce(calls);
  });

  testWidgets('t2 光路台：射中到结算页并上报', (t) async {
    await setUpSize(t);
    final calls = <int>[];
    await t.pumpWidget(
      _scoped(
        calls,
        T2LightPathPage(source: _data('t2_scenes_ch04'), sceneId: 'm1'),
      ),
    );
    LightPathPainter painter() =>
        t.widget<CustomPaint>(find.byKey(const Key('light-canvas'))).painter!
            as LightPathPainter;
    final sc = painter().scene;
    final w = t.getSize(find.byKey(const Key('light-canvas'))).width;
    final dx = (30 - painter().value) / (sc.max - sc.min) * w;
    await t.drag(find.byKey(const Key('light-drag')), Offset(dx, 0));
    await t.pump();
    await _tap(t, 'light-check');
    await _tap(t, 'light-next');
    _expectReportedOnce(calls);
  });

  testWidgets('t2 摄影棚：虚像关答对到结算页并上报', (t) async {
    await setUpSize(t);
    final calls = <int>[];
    await t.pumpWidget(
      _scoped(
        calls,
        CameraStudioPage(source: _data('camera_studio'), sceneId: 'm1'),
      ),
    );
    await _tap(t, 'cam-eye');
    await _tap(t, 'cam-inv-upright');
    await _tap(t, 'cam-size-big');
    await _tap(t, 'cam-real-virtual');
    await _tap(t, 'cam-check');
    await _tap(t, 'cam-next');
    _expectReportedOnce(calls);
  });

  testWidgets('t4 热控曲线：加热到目标到结算页并上报', (t) async {
    await setUpSize(t);
    final calls = <int>[];
    await t.pumpWidget(
      _scoped(
        calls,
        T4CurvePage(source: _data('heat_control'), sceneId: 'wax'),
      ),
    );
    await _tap(t, 'heat-big');
    for (var i = 0; i < 10; i++) {
      await t.pump(const Duration(milliseconds: 400));
    }
    await _tap(t, 'heat-next');
    _expectReportedOnce(calls);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('t4 状态传送带：到达目标到结算页并上报', (t) async {
    await setUpSize(t);
    final calls = <int>[];
    await t.pumpWidget(
      _scoped(
        calls,
        StateConveyorPage(source: _data('state_conveyor'), sceneId: 'c1'),
      ),
    );
    await t.pumpAndSettle();
    await _tap(t, 'state-heat');
    await _tap(t, 'state-next');
    _expectReportedOnce(calls);
  });

  testWidgets('t6 称量台：称、量、算、鉴宝到结算页并上报', (t) async {
    await setUpSize(t);
    final calls = <int>[];
    await t.pumpWidget(
      _scoped(
        calls,
        T6WeighPage(
          source: _data('weigh_appraise'),
          tableSource: _data('substance_table'),
          sceneId: 'w2',
        ),
      ),
    );
    for (final i in [1, 3, 4, 5, 6]) {
      await _tap(t, 'w-weight-$i');
    }
    await _tap(t, 'w-rider-plus');
    await _tap(t, 'w-rider-plus');
    await _tap(t, 'w-record');
    await _tap(t, 'w-put');
    await _tap(t, 'w-v0-m10');
    await _tap(t, 'w-v0-m10');
    for (var i = 0; i < 15; i++) {
      await _tap(t, 'w-v1-m1');
    }
    await _tap(t, 'w-vcheck');
    await t.enterText(find.byKey(const Key('w-rho')), '7.9');
    await _tap(t, 'w-rcheck');
    await _tap(t, 'w-real');
    await _tap(t, 'w-next');
    _expectReportedOnce(calls);
  });
}
