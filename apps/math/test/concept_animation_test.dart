import 'package:flutter_test/flutter_test.dart';

import 'dart:ui' show Canvas, PictureRecorder, Size;

import 'package:lelexue_math/unit01/concept_animation.dart';
import 'package:lelexue_math/unit01/judge.dart';
import 'package:lelexue_math/unit01/unit01_page.dart';
import 'package:material_ui/material_ui.dart';

const _k001 = Unit01Item(
  id: 'math.g3.v1.u01.k001',
  game: 'match_viewpoint',
  prompt: '从上面看是什么？',
  answer: '正方形',
  distractors: ['圆', '三角形'],
);
const _k002 = Unit01Item(
  id: 'math.g3.v1.u01.k002',
  game: 'observe_choice',
  prompt: '从左边看，看到几个方块？',
  answer: '2',
  distractors: ['1', '3'],
);

Widget _app(List<Unit01Item> items) => MaterialApp(
  home: Scaffold(body: Unit01Page(items: items)),
);

void main() {
  testWidgets('match_viewpoint 先播视点换位，再播俯视，之后显示题干', (tester) async {
    await tester.pumpWidget(_app(const [_k001]));
    expect(find.byKey(const Key('concept-animation')), findsOneWidget);
    expect(find.byKey(const Key('prompt')), findsNothing);
    expect(find.text('同一个物体'), findsOneWidget);
    await tester.pump(const Duration(seconds: 13));
    await tester.pump();
    expect(find.text('站到正上面看'), findsOneWidget);
    await tester.pump(const Duration(seconds: 13));
    await tester.pump();
    expect(find.byKey(const Key('concept-animation')), findsNothing);
    expect(find.byKey(const Key('prompt')), findsOneWidget);
  });

  testWidgets('跳过按钮立即进入下一段或题干', (tester) async {
    await tester.pumpWidget(_app(const [_k001]));
    await tester.tap(find.byKey(const Key('concept-skip')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('concept-skip')));
    await tester.pump();
    expect(find.byKey(const Key('prompt')), findsOneWidget);
  });

  testWidgets('MA-04-i：k002/k005/k006 各自答题前播一次对应概念动画', (tester) async {
    const k003 = Unit01Item(
      id: 'math.g3.v1.u01.k003',
      game: 'observe_choice',
      prompt: '从上面看是什么？',
      answer: '圆',
      distractors: ['正方形', '三角形'],
    );
    const k005 = Unit01Item(
      id: 'math.g3.v1.u01.k005',
      game: 'observe_choice',
      prompt: '从上面看，看到几个？',
      answer: '1',
      distractors: ['2', '3'],
    );
    const k006 = Unit01Item(
      id: 'math.g3.v1.u01.k006',
      game: 'observe_choice',
      prompt: '正方体有几个面？',
      answer: '6',
      distractors: ['4', '8'],
    );
    await tester.pumpWidget(_app(const [_k002, k003, k005, k006, _k002]));
    expect(find.text('三个方块排成一排'), findsOneWidget);
    expect(find.byKey(const Key('prompt')), findsNothing);
    await tester.tap(find.byKey(const Key('concept-skip')));
    await tester.pump();
    expect(find.byKey(const Key('prompt')), findsOneWidget);
    // k003 无动画；k005 遮挡。
    await tester.tap(find.byKey(const Key('option-2')));
    await tester.pump();
    await tester.tap(find.text('下一题'));
    await tester.pump();
    expect(find.byKey(const Key('concept-animation')), findsNothing);
    await tester.tap(find.byKey(const Key('option-圆')));
    await tester.pump();
    await tester.tap(find.text('下一题'));
    await tester.pump();
    expect(find.text('两个方块上下叠放'), findsOneWidget);
    await tester.tap(find.byKey(const Key('concept-skip')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('option-1')));
    await tester.pump();
    await tester.tap(find.text('下一题'));
    await tester.pump();
    // k006 六个面：5 镜、15 秒。
    expect(find.text('这是一个正方体'), findsOneWidget);
    await tester.pump(const Duration(seconds: 14));
    expect(find.text('6 个面都是正方形，大小一样'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    await tester.pump();
    expect(find.byKey(const Key('prompt')), findsOneWidget);
    await tester.tap(find.byKey(const Key('option-6')));
    await tester.pump();
    await tester.tap(find.text('下一题'));
    await tester.pump();
    // k002 再次出现：每种只播一次。
    expect(find.byKey(const Key('concept-animation')), findsNothing);
    expect(find.byKey(const Key('prompt')), findsOneWidget);
  });

  testWidgets('MA-04-i：三种动画逐镜字幕且减少动态效果时仍可播完', (tester) async {
    for (final kind in [
      ConceptKind.frontCount,
      ConceptKind.occlusion,
      ConceptKind.cubeFaces,
    ]) {
      var done = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: Scaffold(
              body: ConceptAnimation(
                key: UniqueKey(),
                kind: kind,
                onDone: () => done++,
              ),
            ),
          ),
        ),
      );
      expect(find.text(conceptCaptions[kind]!.first), findsOneWidget);
      await tester.pump(conceptDurationOf(kind) + const Duration(seconds: 1));
      await tester.pump();
      expect(done, 1, reason: kind.name);
    }
    expect(conceptShotCount(ConceptKind.cubeFaces), 5);
    expect(conceptCaptions[ConceptKind.cubeFaces]!.length, 5);
  });

  testWidgets('MA-04-i：每个镜头都能绘制（无异常）', (tester) async {
    for (final kind in ConceptKind.values) {
      final n = conceptShotCount(kind);
      for (var i = 0; i < n; i++) {
        for (final f in [0.01, 0.5, 0.99]) {
          final rec = PictureRecorder();
          ConceptPainter(
            kind,
            (i + f) / n,
          ).paint(Canvas(rec), const Size(400, 600));
          rec.endRecording();
        }
      }
    }
  });

  testWidgets('observe_choice 的 k003 不播概念动画', (tester) async {
    await tester.pumpWidget(
      _app(const [
        Unit01Item(
          id: 'math.g3.v1.u01.k003',
          game: 'observe_choice',
          prompt: '从上面看是什么？',
          answer: '圆',
          distractors: ['正方形', '三角形'],
        ),
      ]),
    );
    expect(find.byKey(const Key('concept-animation')), findsNothing);
    expect(find.byKey(const Key('prompt')), findsOneWidget);
  });

  testWidgets('字幕随镜头切换；每种动画只播一次', (tester) async {
    await tester.pumpWidget(_app(const [_k001, _k001]));
    await tester.pump(const Duration(seconds: 4));
    expect(find.text('从左边看'), findsOneWidget);
    await tester.tap(find.byKey(const Key('concept-skip')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('concept-skip')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('option-正方形')));
    await tester.pump();
    await tester.tap(find.text('下一题'));
    await tester.pump();
    expect(find.byKey(const Key('concept-animation')), findsNothing);
    expect(find.byKey(const Key('prompt')), findsOneWidget);
  });

  testWidgets('减少动态效果时仍显示字幕且可播完', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: Scaffold(body: Unit01Page(items: const [_k001])),
        ),
      ),
    );
    expect(find.text('同一个物体'), findsOneWidget);
    await tester.pump(const Duration(seconds: 13));
    await tester.pump(const Duration(seconds: 13));
    await tester.pump();
    expect(find.byKey(const Key('prompt')), findsOneWidget);
  });
}
