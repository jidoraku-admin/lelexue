import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/templates/t1_param/frame_window_page.dart';
import 'package:lelexue_physics/templates/t1_param/t1_frame.dart';
import 'package:lelexue_physics/templates/template_common.dart';
import 'package:material_ui/material_ui.dart';

// PH-IN-39：R4 窗外列车。
void main() {
  final src = File('assets/pep/g8a/data/frame_window.json').readAsStringSync();

  Widget host({
    String? sceneId,
    TemplateMode mode = TemplateMode.practice,
    TemplateDone? onDone,
  }) => MaterialApp(
    home: FrameWindowPage(
      source: src,
      sceneId: sceneId,
      mode: mode,
      onDone: onDone,
    ),
  );

  Future<void> submit(WidgetTester t) async {
    await t.ensureVisible(find.byKey(const Key('fw-submit')));
    await t.tap(find.byKey(const Key('fw-submit')));
    await t.pump();
  }

  test('relativeVelocity / motionWord 边界', () {
    expect(relativeVelocity(20, 20), 0);
    expect(relativeVelocity(0, 20), -20);
    expect(motionWord(0), 'still');
    expect(motionWord(0.005), 'still');
    expect(motionWord(3), 'forward');
    expect(motionWord(-3), 'backward');
  });

  test('数据解析：键齐全、每个场景有正确参照物，缺键/坏数据报错', () {
    final d = parseFrameWindowData(src);
    for (final k in frameWindowTextKeys) {
      expect(d.text(k), isNotEmpty);
    }
    for (final s in d.scenes) {
      expect(s.refs.any((r) => frameHit(s, r.id)), isTrue, reason: s.id);
    }
    expect(frameHit(d.scenes.first, 'nope'), isFalse);
    final noKey = jsonDecode(src) as Map<String, dynamic>;
    (noKey['texts'] as Map).remove('solved');
    expect(
      () => parseFrameWindowData(jsonEncode(noKey)),
      throwsFormatException,
    );
    final bad = jsonDecode(src) as Map<String, dynamic>;
    (bad['scenes'] as List)[0]['expect'] = 'forward';
    (bad['scenes'] as List)[0]['refs'] = [
      {'id': 'x', 'label': 'x', 'velocity': 20},
    ];
    expect(() => parseFrameWindowData(jsonEncode(bad)), throwsFormatException);
  });

  test('同一档连续场景不超过 3 个', () {
    final m = jsonDecode(src) as Map<String, dynamic>;
    final list = m['scenes'] as List;
    for (var i = 0; i < 4; i++) {
      list[i]['tier'] = 0;
    }
    expect(() => parseFrameWindowData(jsonEncode(m)), throwsFormatException);
  });

  testWidgets('选参照物→文字变化→命中→onDone 一次；错选有原因可再试', (t) async {
    final got = <TemplateResult>[];
    await t.pumpWidget(host(sceneId: 'luggage', onDone: got.add));
    await t.tap(find.byKey(const Key('fw-ref-platform')));
    await t.pump();
    expect(find.textContaining('向前运动'), findsWidgets);
    await submit(t);
    expect(find.byKey(const Key('fw-tip')), findsOneWidget);
    expect(got, isEmpty);
    await t.tap(find.byKey(const Key('fw-ref-carriage')));
    await t.pump();
    expect(find.textContaining('静止不动'), findsWidgets);
    await submit(t);
    expect(find.byKey(const Key('fw-solved')), findsOneWidget);
    expect(got.length, 1);
    expect(got.first.misses, 1);
    expect(got.first.hit, isTrue);
  });

  testWidgets('标准/提高档连错两次提示降档', (t) async {
    await t.pumpWidget(host(sceneId: 'fast-forward'));
    await t.tap(find.byKey(const Key('fw-ref-fastself')));
    await t.pump();
    await submit(t);
    expect(find.textContaining('更简单'), findsNothing);
    await submit(t);
    expect(find.textContaining('更简单'), findsOneWidget);
  });

  testWidgets('readOnly：无目标与提交，onDone 零调用', (t) async {
    var n = 0;
    await t.pumpWidget(
      host(sceneId: 'luggage', mode: TemplateMode.readOnly, onDone: (_) => n++),
    );
    expect(find.byKey(const Key('fw-target')), findsNothing);
    expect(find.byKey(const Key('fw-submit')), findsNothing);
    await t.tap(find.byKey(const Key('fw-ref-carriage')));
    await t.pump();
    expect(find.byKey(const Key('fw-explain')), findsOneWidget);
    expect(n, 0);
  });
}
