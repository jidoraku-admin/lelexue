import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/core/speed_answer.dart';
import 'package:lelexue_physics/templates/t1_param/speed_track_data.dart';
import 'package:lelexue_physics/templates/t1_param/speed_track_page.dart';
import 'package:lelexue_physics/templates/t1_param/t1_speed.dart';
import 'package:lelexue_physics/templates/template_checks.dart';
import 'package:lelexue_physics/templates/template_common.dart';
import 'package:material_ui/material_ui.dart';

// PH-IN-39：R3 赛道测速场（测速场部分）。
void main() {
  final src = File('assets/pep/g8a/data/speed_track.json').readAsStringSync();

  test('数据解析：键齐全、场景够数，缺键与坏数值报错', () {
    final d = parseSpeedTrackData(src);
    for (final k in speedTrackTextKeys) {
      expect(d.text(k), isNotEmpty);
    }
    expect(d.scenes.length, 8);
    expect(
      d.scenes.where((s) => s.askUnit == SpeedUnit.kilometersPerHour),
      isNotEmpty,
    );
    expect(
      () => parseSpeedTrackData('{"texts":{},"scenes":[]}'),
      throwsFormatException,
    );
    final noKey = jsonDecode(src) as Map<String, dynamic>;
    (noKey['texts'] as Map).remove('solved');
    expect(() => parseSpeedTrackData(jsonEncode(noKey)), throwsFormatException);
    final bad = jsonDecode(src) as Map<String, dynamic>;
    (bad['scenes'] as List)[0]['speed'] = 0;
    expect(() => parseSpeedTrackData(jsonEncode(bad)), throwsFormatException);
  });

  test('同一档连续场景不超过 3 个；超过则解析报错', () {
    final d = parseSpeedTrackData(src);
    var run = 1;
    for (var i = 1; i < d.scenes.length; i++) {
      run = d.scenes[i].tier == d.scenes[i - 1].tier ? run + 1 : 1;
      expect(run, lessThanOrEqualTo(speedTrackMaxSameTierRun));
    }
    final m = jsonDecode(src) as Map<String, dynamic>;
    for (var i = 0; i < 4; i++) {
      (m['scenes'] as List)[i]['tier'] = 0;
    }
    expect(() => parseSpeedTrackData(jsonEncode(m)), throwsFormatException);
  });

  test('stopwatchTime：t = s / v，起点为 0，速度非正报错', () {
    expect(stopwatchTime(10, 2), 5);
    expect(stopwatchTime(0, 2), 0);
    expect(stopwatchTime(-3, 2), 0);
    expect(() => stopwatchTime(1, 0), throwsArgumentError);
  });

  test('judgeSpeedValue：容差 2%，km/h 换算，边界', () {
    const mps = SpeedUnit.metersPerSecond;
    const kmh = SpeedUnit.kilometersPerHour;
    expect(judgeSpeedValue(2.5, mps, 2.5), SpeedJudgement.correct);
    expect(judgeSpeedValue(2.54, mps, 2.5), SpeedJudgement.correct);
    expect(judgeSpeedValue(2.6, mps, 2.5), SpeedJudgement.wrongValue);
    expect(judgeSpeedValue(9, kmh, 2.5), SpeedJudgement.correct);
    expect(judgeSpeedValue(2.5, kmh, 2.5), SpeedJudgement.wrongValue);
  });

  test('降档：连错 2 次降一档，基础档不变', () {
    expect(tierAfterMissesGeneric(2, 1), 2);
    expect(tierAfterMissesGeneric(2, 2), 1);
    expect(tierAfterMissesGeneric(0, 5), 0);
  });

  Future<void> open(
    WidgetTester t, {
    TemplateMode mode = TemplateMode.practice,
    TemplateDone? onDone,
    String? sceneId,
  }) async {
    await t.binding.setSurfaceSize(const Size(500, 1400));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(
      MaterialApp(
        home: SpeedTrackPage(
          source: src,
          mode: mode,
          onDone: onDone,
          sceneId: sceneId,
        ),
      ),
    );
  }

  Future<void> answer(WidgetTester t, String v) async {
    await t.enterText(find.byKey(const Key('st-input')), v);
    await t.tap(find.byKey(const Key('st-submit')));
    await t.pump();
  }

  testWidgets('慢慢拖旗（每次只动几个像素）也能一路拖动，不会原地不动', (t) async {
    await open(t);
    final g = await t.startGesture(t.getCenter(find.byKey(const Key('st-track'))));
    for (var i = 0; i < 40; i++) {
      await g.moveBy(const Offset(3, 0));
      await t.pump();
    }
    await g.up();
    await t.pump();
    final text = t.widget<Text>(find.byKey(const Key('st-measured'))).data!;
    expect(text, isNot(contains('旗子在 0 m')));
  });

  testWidgets('流程：旗在起点先提示→拖旗读 s、t→答错有原因→答对上报一次', (t) async {
    final results = <TemplateResult>[];
    await open(t, onDone: results.add);
    // 第一个场景：赛道 20 m、速度 2 m/s。
    await answer(t, '2');
    expect(
      t.widget<Text>(find.byKey(const Key('st-tip'))).data,
      contains('终点旗'),
    );
    await t.drag(find.byKey(const Key('st-track')), const Offset(200, 0));
    await t.pump();
    final text = t.widget<Text>(find.byKey(const Key('st-measured'))).data!;
    expect(text, isNot(contains('旗子在 0 m')));
    await answer(t, '5');
    expect(
      t.widget<Text>(find.byKey(const Key('st-tip'))).data,
      contains('速度'),
    );
    expect(results, isEmpty);
    await answer(t, '2');
    expect(find.byKey(const Key('st-solved')), findsOneWidget);
    expect(find.byKey(const Key('st-lesson')), findsOneWidget);
    expect(results.length, 1);
    expect(results.single.sceneId, 'track-b1');
    expect(results.single.misses, 2);
  });

  testWidgets('放小车跑一趟：旗在起点先提示，拖旗后动画跑完，进度行显示', (t) async {
    await open(t);
    await t.tap(find.byKey(const Key('st-run')));
    await t.pump();
    expect(
      t.widget<Text>(find.byKey(const Key('st-tip'))).data,
      contains('终点旗'),
    );
    await t.drag(find.byKey(const Key('st-track')), const Offset(200, 0));
    await t.pump();
    await t.tap(find.byKey(const Key('st-run')));
    await t.pump(const Duration(milliseconds: 300));
    await t.pumpAndSettle();
    expect(
      t.widget<Text>(find.byKey(const Key('st-progress'))).data,
      contains('0 / 5'),
    );
  });

  testWidgets('提高档：数值对但单位不是要求的，提示单位，可再试', (t) async {
    await open(t, sceneId: 'track-a1');
    await t.drag(find.byKey(const Key('st-track')), const Offset(100, 0));
    await t.pump();
    await answer(t, '5');
    expect(
      t.widget<Text>(find.byKey(const Key('st-tip'))).data,
      contains('单位'),
    );
    await t.tap(find.byKey(const Key('st-unit-kilometersPerHour')));
    await t.pump();
    await answer(t, '18');
    expect(find.byKey(const Key('st-solved')), findsOneWidget);
  });

  testWidgets('连错两次：提高档场景提示换个简单点的', (t) async {
    await open(t, sceneId: 'track-a1');
    await t.drag(find.byKey(const Key('st-track')), const Offset(100, 0));
    await t.pump();
    await answer(t, '1');
    await answer(t, '1');
    expect(
      t.widget<Text>(find.byKey(const Key('st-tip'))).data,
      contains('换个简单点的'),
    );
  });

  testWidgets('只读模式：没有提交按钮，onDone 零调用', (t) async {
    var calls = 0;
    await open(t, mode: TemplateMode.readOnly, onDone: (_) => calls++);
    expect(find.byKey(const Key('st-submit')), findsNothing);
    expect(find.byKey(const Key('st-explain')), findsOneWidget);
    await t.drag(find.byKey(const Key('st-track')), const Offset(100, 0));
    await t.pump();
    expect(calls, 0);
  });

  testWidgets('过关考验：结算处接 TemplateChecks，答完只上报一次', (t) async {
    final bank = File('assets/pep/g8a/data/ch01_application.json')
        .readAsStringSync();
    final mapping = File('assets/pep/g8a/data/check_mapping.json')
        .readAsStringSync();
    var passed = 0;
    await t.binding.setSurfaceSize(const Size(500, 1400));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(
      MaterialApp(
        home: SpeedTrackPage(
          source: src,
          sceneId: 'track-b1',
          check: const CheckSpec(
            bankId: 'ch01_application',
            count: 2,
            knowledgeIds: ['ch01-l2', 'ch01-l3'],
          ),
          checkSource: bank,
          checkMappingSource: mapping,
          onCheckPassed: () => passed++,
        ),
      ),
    );
    await t.drag(find.byKey(const Key('st-track')), const Offset(200, 0));
    await t.pump();
    await answer(t, '2');
    await t.tap(find.byKey(const Key('st-next')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('st-finished')), findsOneWidget);
    // 答错的题回放一次后才算通过：一直点第一个选项直到通过。
    var guard = 0;
    while (passed == 0 && guard++ < 8) {
      await t.ensureVisible(find.byKey(const Key('checks-option-0')));
      await t.tap(find.byKey(const Key('checks-option-0')));
      await t.pump();
      await t.ensureVisible(find.byKey(const Key('checks-next')));
      await t.tap(find.byKey(const Key('checks-next')));
      await t.pumpAndSettle();
    }
    // 考验答完才进结算：考验题已收起，结算页出现。
    expect(passed, 1);
    expect(find.byKey(const Key('checks-option-0')), findsNothing);
    expect(find.byKey(const Key('st-settlement')), findsOneWidget);
  });

  testWidgets('不传 check：结算页没有过关考验', (t) async {
    await open(t, sceneId: 'track-b1');
    await t.drag(find.byKey(const Key('st-track')), const Offset(200, 0));
    await t.pump();
    await answer(t, '2');
    await t.tap(find.byKey(const Key('st-next')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('st-finished')), findsOneWidget);
    expect(find.byKey(const Key('checks-prompt')), findsNothing);
  });
}
