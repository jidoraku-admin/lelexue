// MA-140：学页「动一动」分帧模板：每课有数据、每点一次画面变化、4-1 与文字一致，并有 golden 图。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/learn/demo_frames.dart';
import 'package:lelexue_math/learn/demo_frames_data.dart';
import 'package:lelexue_math/learn/learn_data.dart';
import 'package:lelexue_math/learn/learn_page.dart';
import 'package:material_ui/material_ui.dart';

/// 走查点名「动一动」是空壳的课（1-1～1-3 已有可拖演示，不在此列）。
const _shellLessons = [
  'math.g3.v1.u02.l03',
  'math.g3.v1.u02.l07',
  'math.g3.v1.u04.l01',
  'math.g3.v1.u04.l02',
  'math.g3.v1.u04.l03',
  'math.g3.v1.u04.l04',
  'math.g3.v1.u04.l05',
  'math.g3.v1.u04.l06',
  'math.g3.v1.u04.l07',
  'math.g3.v1.u04.l08',
  'math.g3.v1.u05.l01',
  'math.g3.v1.u05.l02',
  'math.g3.v1.u05.l05',
  'math.g3.v1.u07.l05',
];

LearnLesson _lesson(String id) {
  final unit = id.substring(0, id.indexOf('.l'));
  final no = RegExp(r'u(\d\d)').firstMatch(unit)!.group(1);
  final all = parseLearnUnit(
    File('assets/pep/g3a/learn/unit$no.json').readAsStringSync(),
  );
  return all[id]!;
}

Widget _page(LearnLesson l, int demoScreen) => MaterialApp(
  home: LearnPage(
    title: '学',
    lesson: l,
    jumpTo: demoScreen,
    onLearned: () {},
    explain: null,
  ),
);

void main() {
  test('每个空壳课都有分帧数据，至少 3 帧且每帧有图形和说明', () {
    for (final id in _shellLessons) {
      final f = demoFramesFor(id);
      expect(f, isNotNull, reason: id);
      expect(f!.length, greaterThanOrEqualTo(3), reason: id);
      for (final fr in f) {
        expect(fr.shapes, isNotEmpty, reason: id);
        expect(fr.caption, isNotEmpty, reason: id);
      }
    }
  });

  test('相邻两帧画面不同（点一次必有变化）', () {
    for (final id in _shellLessons) {
      final f = demoFramesFor(id)!;
      for (var i = 0; i + 1 < f.length; i++) {
        final a = f[i], b = f[i + 1];
        final same =
            a.shapes.length == b.shapes.length &&
            a.caption == b.caption &&
            List.generate(
              a.shapes.length,
              (k) => k,
            ).every((k) => identical(a.shapes[k], b.shapes[k]));
        expect(same, isFalse, reason: '$id 第 ${i + 1} 帧');
        expect(a.caption == b.caption, isFalse, reason: id);
      }
    }
  });

  test('模板：帧序号走完一圈回到第一帧', () {
    expect(demoFrameIndex(4, 0), 0);
    expect(demoFrameIndex(4, 3), 3);
    expect(demoFrameIndex(4, 4), 0);
    expect(demoFrameIndex(0, 5), 0);
  });

  test('4-1 演示按「2 个十摆 3 份」：第 3 帧有 6 根十，说明里写 60', () {
    final f = demoFramesFor('math.g3.v1.u04.l01')!;
    int rods(DemoFrame x) =>
        x.shapes.where((s) => s.kind == DemoShapeKind.rect).length;
    expect([rods(f[0]), rods(f[1]), rods(f[2])], [2, 4, 6]);
    expect(f[2].caption, contains('60'));
    final lesson = _lesson('math.g3.v1.u04.l01');
    final text = lesson.screens.firstWhere((s) => s.type == 'demo').text;
    expect(text, contains('2 个十摆 3 份'));
  });

  test('竖式帧的积与课本算式一致', () {
    String result(String id) {
      final last = demoFramesFor(id)!.last;
      final digits =
          last.shapes
              .where(
                (s) =>
                    s.kind == DemoShapeKind.text &&
                    s.color != null &&
                    s.size == 26,
              )
              .toList()
            ..sort((a, b) => b.x.compareTo(a.x));
      return digits.map((s) => s.label).toList().reversed.join();
    }

    expect(result('math.g3.v1.u04.l02'), '69');
    expect(result('math.g3.v1.u04.l03'), '72');
    expect(result('math.g3.v1.u04.l04'), '288');
    expect(result('math.g3.v1.u04.l05'), '915');
  });

  // MA-221：同一课里自带分步文字的演示屏，按文字演示，不被整课分帧盖掉。
  for (final id in ['math.g3.v1.u04.l04', 'math.g3.v1.u05.l05']) {
    testWidgets('$id：分步文字演示屏显示自己的步骤', (t) async {
      t.view.physicalSize = const Size(390, 1600);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final l = _lesson(id);
      final i = l.screens.indexWhere(
        (s) => s.type == 'demo' && s.demoKind == 'steps',
      );
      expect(i, greaterThan(0));
      await t.pumpWidget(_page(l, i));
      await t.pump();
      expect(find.byKey(const Key('frames-demo')), findsNothing);
      await t.tap(find.byKey(const Key('learn-demo-act')));
      await t.pump();
      expect(find.byKey(const Key('steps-demo')), findsOneWidget);
      expect(find.textContaining(l.screens[i].demoSteps[0]), findsWidgets);
    });
  }

  for (final id in _shellLessons) {
    testWidgets('$id：点「动一动」画面和说明都变化', (t) async {
      t.view.physicalSize = const Size(390, 1600);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final l = _lesson(id);
      final i = l.screens.indexWhere((s) => s.type == 'demo');
      await t.pumpWidget(_page(l, i));
      await t.pump();
      expect(find.byKey(const Key('frames-demo')), findsOneWidget);
      String cap() =>
          t.widget<Text>(find.byKey(const Key('frames-demo-caption'))).data!;
      final before = cap();
      expect(find.byKey(const Key('frames-demo-canvas-0')), findsOneWidget);
      await t.tap(find.byKey(const Key('learn-demo-act')));
      await t.pump();
      expect(cap(), isNot(before));
      expect(find.byKey(const Key('frames-demo-canvas-1')), findsOneWidget);
      expect(find.text('你已经动手试过啦。'), findsOneWidget);
    });
  }

  testWidgets('golden：4-1、4-4、5-1、7-5 各一帧', (t) async {
    t.view.physicalSize = const Size(900, 1000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final cases = {
      'u04l01': ('math.g3.v1.u04.l01', 2),
      'u04l04': ('math.g3.v1.u04.l04', 2),
      'u05l01': ('math.g3.v1.u05.l01', 1),
      'u07l05': ('math.g3.v1.u07.l05', 3),
    };
    for (final e in cases.entries) {
      final (id, step) = e.value;
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(20),
              child: DemoFramesDemo(frames: demoFramesFor(id)!, step: step),
            ),
          ),
        ),
      );
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/ma140_${e.key}.png'),
      );
    }
  });
}
