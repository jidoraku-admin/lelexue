import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/templates/t1_param/frame_window_page.dart';
import 'package:lelexue_physics/templates/t1_param/pitch_console_page.dart';
import 'package:lelexue_physics/templates/t1_param/speed_track_page.dart';
import 'package:lelexue_physics/templates/template_common.dart';
import 'package:material_ui/material_ui.dart';

// PH-IN-41：重做游戏页结算页冒烟（第一批：测速场、相框窗、音调台）。
// 用资源数据按指定场景玩到「一组结束」，390 与 1280 宽下结算页都要有结果文字和再来一组按钮。
void main() {
  String data(String name) =>
      File('assets/pep/g8a/data/$name.json').readAsStringSync();
  const sizes = {'390': Size(390, 1400), '1280': Size(1280, 1400)};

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
    final text = t.widget<Text>(finished).data ?? '';
    expect(text.trim(), isNotEmpty, reason: '结算页没有结果文字');
    expect(text, contains('$hits'), reason: '结算页没有显示答对数');
    expect(
      prefix == 'pitch' || prefix == 'st' || prefix == 'fw'
          ? find.byKey(Key('$prefix-settlement'))
          : find.byKey(Key('$prefix-again')),
      findsOneWidget,
    );
  }

  for (final s in sizes.entries) {
    testWidgets('测速场 @${s.key}：答对后结束，结算页显示结果', (t) async {
      await t.binding.setSurfaceSize(s.value);
      addTearDown(() => t.binding.setSurfaceSize(null));
      final got = <TemplateResult>[];
      await t.pumpWidget(
        MaterialApp(
          home: SpeedTrackPage(
            source: data('speed_track'),
            sceneId: 'track-b1',
            onDone: got.add,
          ),
        ),
      );
      await t.drag(find.byKey(const Key('st-track')), const Offset(200, 0));
      await t.pump();
      await t.enterText(find.byKey(const Key('st-input')), '2');
      await tapKey(t, 'st-submit');
      expect(find.byKey(const Key('st-solved')), findsOneWidget);
      await tapKey(t, 'st-next');
      expectSettlement(t, 'st', 1);
      expect(got.length, 1);
      expect(find.byKey(const Key('st-settlement')), findsOneWidget);
      expect(find.textContaining('track-b1'), findsNothing);
      if (s.key == '390') {
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('../goldens/ph_in_83_speedtrack_settlement.png'),
        );
      }
      await t.ensureVisible(find.text('再玩一组'));
      await t.tap(find.text('再玩一组'));
      await t.pump();
      expect(find.byKey(const Key('st-submit')), findsOneWidget);
    });

    testWidgets('相框窗 @${s.key}：答对后结束，结算页显示结果', (t) async {
      await t.binding.setSurfaceSize(s.value);
      addTearDown(() => t.binding.setSurfaceSize(null));
      final got = <TemplateResult>[];
      await t.pumpWidget(
        MaterialApp(
          home: FrameWindowPage(
            source: data('frame_window'),
            sceneId: 'luggage',
            onDone: got.add,
          ),
        ),
      );
      await tapKey(t, 'fw-ref-carriage');
      await tapKey(t, 'fw-submit');
      expect(find.byKey(const Key('fw-solved')), findsOneWidget);
      await tapKey(t, 'fw-next');
      expectSettlement(t, 'fw', 1);
      expect(got.length, 1);
      expect(find.byKey(const Key('fw-settlement')), findsOneWidget);
      if (s.key == '390') {
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('../goldens/ph_in_83_framewindow_settlement.png'),
        );
      }
      await t.ensureVisible(find.text('再玩一组'));
      await t.tap(find.text('再玩一组'));
      await t.pump();
      expect(find.byKey(const Key('fw-submit')), findsOneWidget);
    });

    testWidgets('音调台 @${s.key}：答对后结束，结算页显示结果', (t) async {
      await t.binding.setSurfaceSize(s.value);
      addTearDown(() => t.binding.setSurfaceSize(null));
      final got = <TemplateResult>[];
      await t.pumpWidget(
        MaterialApp(
          home: PitchConsolePage(
            source: data('pitch_console'),
            sceneId: 'l1',
            onDone: got.add,
          ),
        ),
      );
      // l1：只把振幅调到 70%～100%，频率不动。
      await t.drag(find.byKey(const Key('pitch-amp')), const Offset(2000, 0));
      await t.pump();
      await tapKey(t, 'pitch-submit');
      expect(find.byKey(const Key('pitch-solved')), findsOneWidget);
      await tapKey(t, 'pitch-next');
      expectSettlement(t, 'pitch', 1);
      expect(got.length, 1);
      await t.ensureVisible(find.text('再玩一组'));
      await t.tap(find.text('再玩一组'));
      await t.pump();
      expect(find.byKey(const Key('pitch-submit')), findsOneWidget);
    });
  }
}
