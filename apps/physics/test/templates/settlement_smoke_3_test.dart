import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/physics_settlement.dart';
import 'package:lelexue_physics/templates/t2_light/t2_light_page.dart';
import 'package:lelexue_physics/templates/t4_curve/t4_curve_page.dart';
import 'package:lelexue_physics/templates/t6_weigh/t6_weigh_page.dart';
import 'package:lelexue_physics/templates/template_common.dart';
import 'package:material_ui/material_ui.dart';

import '../support/settlement_expect.dart';

// PH-IN-41：重做游戏页结算页冒烟（第三批：光路台、热控曲线、称量台、书院考场）。
// 390 与 1280 宽下玩到结束，结算页要有结果文字和再来一组（或关闭）按钮。
void main() {
  const dir = 'assets/pep/g8a/data';
  String data(String name) => File('$dir/$name.json').readAsStringSync();
  const sizes = {'390': Size(390, 3000), '1280': Size(1280, 3000)};

  Future<void> tapKey(WidgetTester t, String key) async {
    final f = find.byKey(Key(key));
    await t.ensureVisible(f);
    await t.tap(f);
    await t.pump();
  }

  void expectSettlement(WidgetTester t, String prefix, int hits) {
    expect(t.takeException(), isNull);
    final finished = find.byKey(Key('$prefix-finished'));
    expect(finished, findsOneWidget);
    if (t.widget(finished) is PhysicsSettlement) {
      // PH-IN-83：已换统一结算页，结果文字在小结行里。
      expect(find.textContaining('$hits'), findsWidgets);
      expect(find.byKey(Key('$prefix-again')), findsOneWidget);
      return;
    }
    final text = t.widget<Text>(finished).data ?? '';
    expect(text.trim(), isNotEmpty, reason: '结算页没有结果文字');
    expect(text, contains('$hits'), reason: '结算页没有显示答对数');
    expect(find.byKey(Key('$prefix-again')), findsOneWidget);
  }

  for (final s in sizes.entries) {
    testWidgets('光路台 @${s.key}：射中后结束，结算页显示结果', (t) async {
      await t.binding.setSurfaceSize(s.value);
      addTearDown(() => t.binding.setSurfaceSize(null));
      final got = <TemplateResult>[];
      await t.pumpWidget(
        MaterialApp(
          home: T2LightPathPage(
            source: data('t2_scenes_ch04'),
            sceneId: 'm1',
            onDone: got.add,
          ),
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
      await tapKey(t, 'light-check');
      expect(find.byKey(const Key('light-solved')), findsOneWidget);
      await tapKey(t, 'light-next');
      expectSettlement(t, 'light', 1);
      expect(got.length, 1);
      await tapKey(t, 'light-again');
      expect(find.byKey(const Key('light-check')), findsOneWidget);
    });

    testWidgets('热控曲线 @${s.key}：加热到目标后结束，结算页显示结果', (t) async {
      await t.binding.setSurfaceSize(s.value);
      addTearDown(() => t.binding.setSurfaceSize(null));
      final got = <TemplateResult>[];
      await t.pumpWidget(
        MaterialApp(
          home: T4CurvePage(
            source: data('heat_control'),
            sceneId: 'wax',
            onDone: got.add,
          ),
        ),
      );
      await tapKey(t, 'heat-big');
      for (var i = 0; i < 10; i++) {
        await t.pump(const Duration(milliseconds: 400));
      }
      expect(find.byKey(const Key('heat-solved')), findsOneWidget);
      await tapKey(t, 'heat-next');
      expect(t.takeException(), isNull);
      expect(find.byKey(const Key('heat-settlement')), findsOneWidget);
      expectSettlementShown();
      expect(got.length, 1);
      await t.ensureVisible(find.text('再玩一组'));
      await t.tap(find.text('再玩一组'));
      await t.pump();
      expect(find.byKey(const Key('heat-big')), findsOneWidget);
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('称量台 @${s.key}：称、量、算、鉴宝后结束，结算页显示结果', (t) async {
      await t.binding.setSurfaceSize(s.value);
      addTearDown(() => t.binding.setSurfaceSize(null));
      final got = <TemplateResult>[];
      await t.pumpWidget(
        MaterialApp(
          home: T6WeighPage(
            source: data('weigh_appraise'),
            tableSource: data('substance_table'),
            sceneId: 'w2',
            onDone: got.add,
          ),
        ),
      );
      for (final i in [1, 3, 4, 5, 6]) {
        await tapKey(t, 'w-weight-$i');
      }
      await tapKey(t, 'w-rider-plus');
      await tapKey(t, 'w-rider-plus');
      await tapKey(t, 'w-record');
      await tapKey(t, 'w-put');
      await tapKey(t, 'w-v0-m10');
      await tapKey(t, 'w-v0-m10');
      for (var i = 0; i < 15; i++) {
        await tapKey(t, 'w-v1-m1');
      }
      await tapKey(t, 'w-vcheck');
      await t.enterText(find.byKey(const Key('w-rho')), '7.9');
      await tapKey(t, 'w-rcheck');
      await tapKey(t, 'w-real');
      expect(find.byKey(const Key('w-solved')), findsOneWidget);
      await tapKey(t, 'w-next');
      expect(t.takeException(), isNull);
      expect(find.byKey(const Key('w-settlement')), findsOneWidget);
      expectSettlementShown();
      expect(got.length, 1);
      await t.ensureVisible(find.text('再玩一组'));
      await t.tap(find.text('再玩一组'));
      await t.pump();
      expect(find.byKey(const Key('w-goal')), findsOneWidget);
    });
  }
}
