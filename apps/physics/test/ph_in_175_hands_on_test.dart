// PH-IN-175：匀速与变速先猜后量；平面镜小题答错讲道理。
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/ch04_mirror_image_observation.dart';
import 'package:lelexue_physics/ch04_mirror_image_series_page.dart';
import 'package:lelexue_physics/core/uniform_motion.dart';
import 'package:lelexue_physics/p3_uniform_page.dart';
import 'package:material_ui/material_ui.dart';

import 'support/ch01_fixture.dart';
import 'support/mirror_try.dart';

void main() {
  testWidgets('匀速与变速：可先猜，量完答题后反馈里对照猜测', (tester) async {
    tester.view.physicalSize = const Size(900, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: P3UniformPage(questions: p3UniformQuestions, source: p3PageSource),
      ),
    );
    final q = p3UniformQuestions.first;
    final actual = q.judge(MotionKind.uniform) ? MotionKind.uniform : MotionKind.variable;
    final wrong = actual == MotionKind.uniform ? MotionKind.variable : MotionKind.uniform;
    // 故意猜错
    await tester.tap(find.byKey(Key('p3-guess-${wrong.name}')));
    await tester.pump();
    expect(find.byKey(const Key('p3-guess-made')), findsOneWidget);
    for (var i = 1; i < q.cumulativeM.length; i++) {
      await tester.ensureVisible(find.byKey(Key('p3-seg-$i')));
      await tester.tap(find.byKey(Key('p3-seg-$i')));
      await tester.pump();
    }
    final key = Key(actual == MotionKind.uniform ? 'p3-uniform' : 'p3-variable');
    await tester.ensureVisible(find.byKey(key));
    await tester.tap(find.byKey(key));
    await tester.pump();
    final t = tester.widget<Text>(find.byKey(const Key('p3-feedback'))).data!;
    expect(t, contains('和你先猜的不一样'));
  });

  testWidgets('平面镜小题答错：除了正确答案还讲道理', (tester) async {
    final src = File('assets/pep/g8a/data/ch04-observation-mirror-image.json')
        .readAsStringSync();
    final data = parseMirrorData(src);
    expect(data.questions.every((q) => q.why.isNotEmpty), isTrue);
    expect(jsonDecode(src)['questions'][0]['q'], contains('25 厘米'));
    await tester.pumpWidget(
      MaterialApp(home: Ch04MirrorImageSeriesPage(source: src)),
    );
    await tester.tap(find.byKey(const Key('mirror-guess-10')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('mirror-set-10')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('mirror-set-20')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('mirror-compare')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('mirror-series-start')));
    await tester.pump();
    final q = data.questions.first;
    final wrongIdx = q.answer == 0 ? 1 : 0;
    // PH-IN-176：Q1 要求先在图上试蜡烛位置，没试之前选项点不了。
    expect(q.tryDistances, isNotEmpty);
    await tester.tap(find.byKey(Key('mirror-opt-$wrongIdx')), warnIfMissed: false);
    await tester.pump();
    expect(find.textContaining(q.why), findsNothing);
    await mirrorAnswer(tester, q, wrongIdx);
    // 选了哪个错项，就讲那一项错在哪。
    expect(find.textContaining(q.whyByOption[q.options[wrongIdx]]!), findsOneWidget);
    expect(find.textContaining(q.why), findsOneWidget);
  });

  testWidgets('平面镜小题 Q1：试蜡烛位置后图上画出像（golden）', (tester) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final src = File('assets/pep/g8a/data/ch04-observation-mirror-image.json')
        .readAsStringSync();
    await tester.pumpWidget(
      MaterialApp(
        home: RepaintBoundary(
          key: const Key('shot'),
          child: Ch04MirrorImageSeriesPage(source: src),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('mirror-guess-10')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('mirror-set-10')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('mirror-set-20')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('mirror-compare')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('mirror-series-start')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('mirror-try-25')));
    await tester.pump();
    expect(find.byKey(const Key('mirror-try-diagram')), findsOneWidget);
    await expectLater(
      find.byKey(const Key('shot')),
      matchesGoldenFile('goldens/ph_in_176_mirror_try.png'),
    );
  });
}
