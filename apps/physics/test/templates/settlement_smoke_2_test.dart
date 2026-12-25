import 'package:lelexue_physics/physics_settlement.dart';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/templates/t2_light/camera_studio_page.dart';
import 'package:lelexue_physics/templates/t3_gauge/t3_gauge_page.dart';
import 'package:lelexue_physics/templates/t4_curve/state_conveyor_page.dart';
import 'package:lelexue_physics/templates/template_common.dart';
import 'package:material_ui/material_ui.dart';

import '../support/settlement_expect.dart';

// PH-IN-41：重做游戏页结算页冒烟（第二批：状态传送带、摄影棚、读数台）。
// 390 与 1280 宽下玩到「一组结束」，结算页要有结果文字和再来一组按钮。
void main() {
  String data(String name) =>
      File('assets/pep/g8a/data/$name.json').readAsStringSync();
  const sizes = {'390': Size(390, 2400), '1280': Size(1280, 2400)};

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
    testWidgets('状态传送带 @${s.key}：到达目标后结束，结算页显示结果', (t) async {
      await t.binding.setSurfaceSize(s.value);
      addTearDown(() => t.binding.setSurfaceSize(null));
      final got = <TemplateResult>[];
      await t.pumpWidget(
        MaterialApp(
          home: StateConveyorPage(
            source: data('state_conveyor'),
            sceneId: 'c1',
            onDone: got.add,
          ),
        ),
      );
      await t.pumpAndSettle();
      await tapKey(t, 'state-heat');
      expect(find.byKey(const Key('state-solved')), findsOneWidget);
      await tapKey(t, 'state-next');
      expect(t.takeException(), isNull);
      expect(find.byKey(const Key('state-settlement')), findsOneWidget);
      expectSettlementShown();
      expect(got.length, 1);
      if (s.key == '390') {
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile(
            '../goldens/ph_in_83_state_conveyor_settlement.png',
          ),
        );
      }
      await t.ensureVisible(find.text('再玩一组'));
      await t.tap(find.text('再玩一组'));
      await t.pump();
      expect(find.byKey(const Key('state-heat')), findsOneWidget);
    });

    testWidgets('摄影棚 @${s.key}：虚像关答对后结束，结算页显示结果', (t) async {
      await t.binding.setSurfaceSize(s.value);
      addTearDown(() => t.binding.setSurfaceSize(null));
      final got = <TemplateResult>[];
      await t.pumpWidget(
        MaterialApp(
          home: CameraStudioPage(
            source: data('camera_studio'),
            sceneId: 'm1',
            onDone: got.add,
          ),
        ),
      );
      await tapKey(t, 'cam-eye');
      await tapKey(t, 'cam-inv-upright');
      await tapKey(t, 'cam-size-big');
      await tapKey(t, 'cam-real-virtual');
      await tapKey(t, 'cam-check');
      expect(find.byKey(const Key('cam-solved')), findsOneWidget);
      await tapKey(t, 'cam-next');
      expectSettlement(t, 'cam', 1);
      expect(got.length, 1);
      await tapKey(t, 'cam-again');
      expect(find.byKey(const Key('cam-goal')), findsOneWidget);
    });

    testWidgets('读数台 @${s.key}：答对后结束，结算页显示结果', (t) async {
      await t.binding.setSurfaceSize(s.value);
      addTearDown(() => t.binding.setSurfaceSize(null));
      final got = <TemplateResult>[];
      await t.pumpWidget(
        MaterialApp(
          home: T3GaugePage(
            source: data('t3_gauge_ruler'),
            sceneId: 'ruler-b1',
            onDone: got.add,
          ),
        ),
      );
      final start = double.parse(
        RegExp(r'([\d.]+) cm')
            .firstMatch(
              t.widget<Text>(find.byKey(const Key('t3-start'))).data!,
            )!
            .group(1)!,
      );
      final end = start + 3.5;
      final base = (end * 10).round() / 10;
      t.widget<Slider>(find.byKey(const Key('t3-base'))).onChanged!(base);
      await t.pump();
      await tapKey(t, 't3-submit');
      expect(find.byKey(const Key('t3-solved')), findsOneWidget);
      await tapKey(t, 't3-next');
      expect(t.takeException(), isNull);
      expect(find.byKey(const Key('t3-settlement')), findsOneWidget);
      expectSettlementShown();
      expect(got.length, 1);
      if (s.key == '390') {
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('../goldens/ph_in_83_gauge_settlement.png'),
        );
      }
      await t.ensureVisible(find.text('再玩一组'));
      await t.tap(find.text('再玩一组'));
      await t.pump();
      expect(find.byKey(const Key('t3-submit')), findsOneWidget);
    });
  }
}
