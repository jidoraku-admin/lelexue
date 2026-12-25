import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/templates/t1_param/pitch_console_page.dart';
import 'package:lelexue_physics/templates/t1_param/t1_pitch.dart';
import 'package:lelexue_physics/templates/template_checks.dart';
import 'package:lelexue_physics/templates/template_common.dart';
import 'package:material_ui/material_ui.dart';

// PH-IN-39：R5 调音台。
void main() {
  final src = File('assets/pep/g8a/data/pitch_console.json').readAsStringSync();

  Widget host({
    String? sceneId,
    TemplateMode mode = TemplateMode.practice,
    TemplateDone? onDone,
  }) => MaterialApp(
    home: PitchConsolePage(
      source: src,
      sceneId: sceneId,
      mode: mode,
      onDone: onDone,
    ),
  );

  Future<void> submit(WidgetTester t) async {
    await t.ensureVisible(find.byKey(const Key('pitch-submit')));
    await t.tap(find.byKey(const Key('pitch-submit')));
    await t.pump();
  }

  double phaseOf(WidgetTester t) =>
      (t.widget<CustomPaint>(find.byKey(const Key('pitch-wave'))).painter!
              as PitchWavePainter)
          .phase;

  test('pitchHit / loudnessHit 边界', () {
    expect(pitchHit(600, 600, tolHz: 0), isTrue);
    expect(pitchHit(660, 600, tolHz: 60), isTrue);
    expect(pitchHit(661, 600, tolHz: 60), isFalse);
    expect(loudnessHit(0.7, 0.7, 1), isTrue);
    expect(loudnessHit(0.69, 0.7, 1), isFalse);
    expect(loudnessHit(1, 0.7, 1), isTrue);
  });

  test('滑块显示 70% 时响度题判命中（PH-IN-81 边界放宽）', () {
    final d = parsePitchConsoleData(src);
    final l1 = d.scenes.firstWhere((s) => s.id == 'l1');
    expect(pitchSceneHit(l1, l1.startFreq, 0.696), isTrue);
    final b1 = d.scenes.firstWhere((s) => s.id == 'b1');
    expect(pitchSceneHit(b1, b1.targetFreq, 0.696), isTrue);
    expect(pitchSceneHit(l1, l1.startFreq, 0.3), isFalse);
  });

  test('changedWhat 四类', () {
    expect(changedWhat(300, 0.5, 300, 0.5), 'none');
    expect(changedWhat(300, 0.5, 500, 0.5), 'pitch');
    expect(changedWhat(300, 0.5, 300, 0.9), 'loudness');
    expect(changedWhat(300, 0.5, 500, 0.9), 'both');
  });

  test('pitchSceneHit：响度关频率须保持；放宽倍数生效', () {
    final d = parsePitchConsoleData(src);
    final l1 = d.scenes.firstWhere((s) => s.id == 'l1');
    expect(pitchSceneHit(l1, 400, 0.9), isTrue);
    expect(pitchSceneHit(l1, 600, 0.9), isFalse);
    final p1 = d.scenes.firstWhere((s) => s.id == 'p1');
    expect(pitchSceneHit(p1, 650, 0.5), isTrue);
    expect(pitchSceneHit(p1, 680, 0.5), isFalse);
    expect(pitchSceneHit(p1, 680, 0.5, widen: 1.5), isTrue);
  });

  test('数据解析：键齐全、起点不命中，缺键/坏数据报错', () {
    final d = parsePitchConsoleData(src);
    for (final k in pitchConsoleTextKeys) {
      expect(d.text(k), isNotEmpty);
    }
    for (final s in d.scenes) {
      expect(pitchSceneHit(s, s.startFreq, s.startAmp), isFalse, reason: s.id);
    }
    final noKey = jsonDecode(src) as Map<String, dynamic>;
    (noKey['texts'] as Map).remove('solved');
    expect(
      () => parsePitchConsoleData(jsonEncode(noKey)),
      throwsFormatException,
    );
    final bad = jsonDecode(src) as Map<String, dynamic>;
    (bad['scenes'] as List)[0]['targetFreq'] = 5000;
    expect(() => parsePitchConsoleData(jsonEncode(bad)), throwsFormatException);
  });

  test('同一目标类型连续不超过 3 个', () {
    final m = jsonDecode(src) as Map<String, dynamic>;
    final list = m['scenes'] as List;
    for (var i = 0; i < 4; i++) {
      list.add(Map<String, dynamic>.from(list[0] as Map)..['id'] = 'x$i');
    }
    expect(() => parsePitchConsoleData(jsonEncode(m)), throwsFormatException);
  });

  testWidgets('拖滑杆→读数变化；只改响度有原因提示可再试', (t) async {
    final got = <TemplateResult>[];
    await t.pumpWidget(host(sceneId: 'p1', onDone: got.add));
    expect(find.textContaining('300 Hz'), findsOneWidget);
    await t.drag(find.byKey(const Key('pitch-amp')), const Offset(120, 0));
    await t.pump();
    await submit(t);
    expect(find.textContaining('改的是响度'), findsOneWidget);
    expect(got, isEmpty);
    await t.drag(find.byKey(const Key('pitch-freq')), const Offset(2000, 0));
    await t.pump();
    expect(find.textContaining('1000 Hz'), findsOneWidget);
    await submit(t);
    expect(find.byKey(const Key('pitch-tip')), findsOneWidget);
    expect(got, isEmpty);
    await t.drag(find.byKey(const Key('pitch-freq')), const Offset(-2000, 0));
    await t.pump();
    expect(find.textContaining('100 Hz'), findsOneWidget);
  });

  testWidgets('命中：频率落入目标范围→onDone 一次', (t) async {
    final got = <TemplateResult>[];
    await t.pumpWidget(host(sceneId: 'p1', onDone: got.add));
    final r = t.getRect(find.byKey(const Key('pitch-freq')));
    // 点轨道上约 600 Hz 的位置（轨道左右各留约 24px 内边距），再按读数微调。
    final x = r.left + 24 + (r.width - 48) * (600 - 100) / 900;
    await t.tapAt(Offset(x, r.center.dy));
    await t.pump();
    final txt = t
        .widget<Text>(find.byKey(const Key('pitch-freq-readout')))
        .data!;
    final hz = int.parse(RegExp(r'(\d+) Hz').firstMatch(txt)!.group(1)!);
    expect(hz, inInclusiveRange(540, 660));
    await submit(t);
    expect(got.length, 1);
    expect(got.first.hit, isTrue);
    expect(find.byKey(const Key('pitch-solved')), findsOneWidget);
  });

  testWidgets('暂停后波形相位不再前进，继续后恢复', (t) async {
    await t.pumpWidget(host(sceneId: 'p1'));
    await t.pump(const Duration(milliseconds: 300));
    final p1 = phaseOf(t);
    expect(p1, greaterThan(0));
    await t.tap(find.byKey(const Key('pitch-pause')));
    await t.pump();
    final p2 = phaseOf(t);
    await t.pump(const Duration(milliseconds: 500));
    expect(phaseOf(t), p2);
    await t.tap(find.byKey(const Key('pitch-pause')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    expect(phaseOf(t), greaterThan(p2));
  });

  testWidgets('readOnly：无目标与提交，onDone 零调用', (t) async {
    var n = 0;
    await t.pumpWidget(
      host(sceneId: 'p1', mode: TemplateMode.readOnly, onDone: (_) => n++),
    );
    expect(find.byKey(const Key('pitch-target')), findsNothing);
    expect(find.byKey(const Key('pitch-submit')), findsNothing);
    expect(find.byKey(const Key('pitch-explain')), findsOneWidget);
    expect(n, 0);
  });

  Future<void> reachFinished(WidgetTester t) async {
    final r = t.getRect(find.byKey(const Key('pitch-freq')));
    await t.tapAt(
      Offset(r.left + 24 + (r.width - 48) * (600 - 100) / 900, r.center.dy),
    );
    await t.pump();
    await submit(t);
    await t.ensureVisible(find.byKey(const Key('pitch-next')));
    await t.tap(find.byKey(const Key('pitch-next')));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const Key('pitch-finished')), findsOneWidget);
  }

  testWidgets('过关考验：结算处接 TemplateChecks，答完只上报一次', (t) async {
    final bank = File('assets/pep/g8a/data/ch02-sound-application.json')
        .readAsStringSync();
    final mapping = File('assets/pep/g8a/data/check_mapping.json')
        .readAsStringSync();
    var passed = 0;
    await t.binding.setSurfaceSize(const Size(500, 1400));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(
      MaterialApp(
        home: PitchConsolePage(
          source: src,
          sceneId: 'p1',
          check: const CheckSpec(
            bankId: 'ch02-sound-application',
            count: 2,
            knowledgeIds: ['ch02-l3', 'ch02-l4'],
          ),
          checkSource: bank,
          checkMappingSource: mapping,
          onCheckPassed: () => passed++,
        ),
      ),
    );
    await reachFinished(t);
    // 结算页：按钮写「下一步」，小测不在同页
    expect(find.text('返回观测区'), findsNothing);
    expect(find.byKey(const Key('checks-prompt')), findsNothing);
    final next = find.descendant(
      of: find.byKey(const Key('pitch-settlement')),
      matching: find.text('下一步'),
    );
    expect(next, findsOneWidget);
    await t.ensureVisible(next);
    await t.tap(next);
    await t.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const Key('pitch-settlement')), findsNothing);
    expect(find.byKey(const Key('checks-prompt')), findsOneWidget);
    var guard = 0;
    while (find.byKey(const Key('checks-passed')).evaluate().isEmpty &&
        guard++ < 8) {
      await t.ensureVisible(find.byKey(const Key('checks-option-0')));
      await t.tap(find.byKey(const Key('checks-option-0')));
      await t.pump();
      await t.ensureVisible(find.byKey(const Key('checks-next')));
      await t.tap(find.byKey(const Key('checks-next')));
      await t.pump(const Duration(milliseconds: 300));
    }
    expect(find.byKey(const Key('checks-passed')), findsOneWidget);
    expect(passed, 1);
  });

  testWidgets('不传 check：结算页没有过关考验', (t) async {
    await t.binding.setSurfaceSize(const Size(500, 1400));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(host(sceneId: 'p1'));
    await reachFinished(t);
    expect(find.byKey(const Key('checks-prompt')), findsNothing);
    expect(find.text('下一步'), findsWidgets);
  });
}
