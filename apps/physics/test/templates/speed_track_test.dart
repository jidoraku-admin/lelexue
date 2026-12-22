import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/core/speed_answer.dart';
import 'package:lelexue_physics/templates/t1_param/speed_track_data.dart';
import 'package:lelexue_physics/templates/t1_param/speed_track_page.dart';
import 'package:lelexue_physics/templates/t1_param/t1_speed.dart';
import 'package:lelexue_physics/templates/template_common.dart';
import 'package:material_ui/material_ui.dart';

// PH-IN-39：R3 赛道测速场（T1，P2 平均速度）。
void main() {
  final src = File('assets/pep/g8a/data/speed_track.json').readAsStringSync();

  Future<void> pump(
    WidgetTester t, {
    TemplateMode mode = TemplateMode.practice,
    TemplateDone? onDone,
    String? sceneId,
  }) => t.pumpWidget(
    MaterialApp(
      home: SpeedTrackPage(
        source: src,
        mode: mode,
        onDone: onDone,
        sceneId: sceneId,
      ),
    ),
  );

  test('数据解析：键齐全、场景够数，缺键与坏计时点报错', () {
    final d = parseSpeedTrackData(src);
    for (final k in speedTrackTextKeys) {
      expect(d.text(k), isNotEmpty);
    }
    expect(d.scenes.length, greaterThanOrEqualTo(8));
    expect(() => parseSpeedTrackData('{"texts":{},"scenes":[]}'),
        throwsFormatException);
    final noKey = jsonDecode(src) as Map<String, dynamic>;
    (noKey['texts'] as Map).remove('solved');
    expect(() => parseSpeedTrackData(jsonEncode(noKey)), throwsFormatException);
    final bad = jsonDecode(src) as Map<String, dynamic>;
    (bad['scenes'] as List)[0]['checkpoints'] = [
      [0, 0],
      [4, 8],
      [2, 9],
    ];
    expect(() => parseSpeedTrackData(jsonEncode(bad)), throwsFormatException);
    final far = jsonDecode(src) as Map<String, dynamic>;
    (far['scenes'] as List)[0]['targetIndex'] = 99;
    expect(() => parseSpeedTrackData(jsonEncode(far)), throwsFormatException);
  });

  test('同一档连续场景不超过 3 个；超过则解析报错', () {
    final d = parseSpeedTrackData(src);
    var run = 1;
    for (var i = 1; i < d.scenes.length; i++) {
      run = d.scenes[i].tier == d.scenes[i - 1].tier ? run + 1 : 1;
      expect(run, lessThanOrEqualTo(speedTrackMaxSameTierRun));
    }
    final m = jsonDecode(src) as Map<String, dynamic>;
    final sc = m['scenes'] as List;
    for (var i = 0; i < 4; i++) {
      sc[i]['tier'] = 0;
    }
    expect(() => parseSpeedTrackData(jsonEncode(m)), throwsFormatException);
  });

  test('纯逻辑：最近计时点、平均速度、起点报错', () {
    const cps = [Checkpoint(0, 0), Checkpoint(4, 8), Checkpoint(10, 12)];
    expect(nearestCheckpoint(cps, -3), 0);
    expect(nearestCheckpoint(cps, 6.9), 1);
    expect(nearestCheckpoint(cps, 7.1), 2);
    expect(nearestCheckpoint(cps, 99), 2);
    expect(averageSpeedTo(cps, 1), 0.5);
    expect(averageSpeedTo(cps, 2), closeTo(10 / 12, 1e-9));
    expect(() => averageSpeedTo(cps, 0), throwsArgumentError);
    expect(checkpointsValid(cps), isTrue);
    expect(checkpointsValid(const [Checkpoint(0, 0), Checkpoint(1, 1)]), isFalse);
  });

  test('所有场景的标准答案能被 judgeSpeedAnswer 接受（m/s 与 km/h）', () {
    for (final s in parseSpeedTrackData(src).scenes) {
      final v = averageSpeedTo(s.checkpoints, s.targetIndex);
      expect(judgeSpeedAnswer('$v m/s', v), SpeedJudgement.correct);
      expect(judgeSpeedAnswer('${v * 3.6} km/h', v), SpeedJudgement.correct);
      expect(judgeSpeedAnswer('${v * 2} m/s', v), SpeedJudgement.wrongValue);
      expect(judgeSpeedAnswer('$v kg', v), SpeedJudgement.wrongUnit);
      expect(judgeSpeedAnswer('$v', v), SpeedJudgement.missingUnit);
    }
  });

  testWidgets('流程：先答错出提示可再试，再答对出现 solved 且 onDone 一次', (t) async {
    final got = <TemplateResult>[];
    await pump(t, onDone: got.add);
    await t.pumpAndSettle();
    // s1：目标 6 m（下标 3），v = 0.5 m/s。旗还在 2 m 处，先提示去拖旗。
    await t.enterText(find.byKey(const Key('t1-answer')), '0.5 m/s');
    await t.tap(find.byKey(const Key('t1-submit')));
    await t.pump();
    expect(find.byKey(const Key('t1-tip')), findsOneWidget);
    expect(got, isEmpty);
    // 向右拖到 6 m（赛道 8 m，每 m 约占 1/8 宽）。
    await t.drag(find.byKey(const Key('t1-track')), const Offset(300, 0));
    await t.pump();
    expect(find.textContaining('6 m'), findsWidgets);
    await t.enterText(find.byKey(const Key('t1-answer')), '1 m/s');
    await t.tap(find.byKey(const Key('t1-submit')));
    await t.pump();
    expect(find.byKey(const Key('t1-tip')), findsOneWidget);
    expect(find.byKey(const Key('t1-solved')), findsNothing);
    expect(got, isEmpty);
    await t.enterText(find.byKey(const Key('t1-answer')), '0.5 m/s');
    await t.tap(find.byKey(const Key('t1-submit')));
    await t.pump();
    expect(find.byKey(const Key('t1-solved')), findsOneWidget);
    expect(got.length, 1);
    expect(got.first.templateId, 't1');
    expect(got.first.misses, 1);
  });

  testWidgets('readOnly：没有提交按钮，onDone 零调用', (t) async {
    var calls = 0;
    await pump(t, mode: TemplateMode.readOnly, onDone: (_) => calls++);
    await t.pumpAndSettle();
    expect(find.byKey(const Key('t1-submit')), findsNothing);
    expect(find.byKey(const Key('t1-explain')), findsOneWidget);
    await t.drag(find.byKey(const Key('t1-track')), const Offset(300, 0));
    await t.pump();
    expect(calls, 0);
  });

  testWidgets('连错 2 次：标准档场景出现降档提示', (t) async {
    await pump(t, sceneId: 's4');
    await t.pumpAndSettle();
    await t.drag(find.byKey(const Key('t1-track')), const Offset(900, 0));
    await t.pump();
    for (var i = 0; i < 2; i++) {
      await t.enterText(find.byKey(const Key('t1-answer')), '9 m/s');
      await t.tap(find.byKey(const Key('t1-submit')));
      await t.pump();
    }
    expect(find.textContaining('简单点'), findsOneWidget);
    expect(tierAfterMissesGeneric(1, 2), 0);
    expect(tierAfterMissesGeneric(0, 2), 0);
  });
}
