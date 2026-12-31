import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/concept_ops/lens_bench_page.dart';

import 'support/unlocked_storage.dart';
import 'package:lelexue_physics/ch05_lens_concept_page.dart';
import 'package:lelexue_physics/data/choice_level.dart';
import 'package:lelexue_physics/entry.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';

void main() {
  late ChoiceLevel ch05LensConceptLevel;
  late List<ChoiceQuestion> ch05LensConceptQuestions;
  setUpAll(() {
    ch05LensConceptLevel = const ChoiceLevelLoader()
        .parseLevel(File('assets/pep/g8a/data/ch05-lens-concept.json').readAsStringSync());
    ch05LensConceptQuestions = ch05LensConceptLevel.questions;
  });

  test('第五章概念关共 5 题，每题只有一个正确选项且在范围内', () {
    expect(ch05LensConceptQuestions.length, 5);
    for (final q in ch05LensConceptQuestions) {
      expect(q.options.length, greaterThanOrEqualTo(2));
      expect(q.correctIndex, inInclusiveRange(0, q.options.length - 1));
      expect(q.options.toSet().length, q.options.length, reason: q.prompt);
    }
  });

  test('判题：只有正确选项判对', () {
    final q = ch05LensConceptQuestions.first;
    expect(q.judge(q.correctIndex), isTrue);
    for (var i = 0; i < q.options.length; i++) {
      if (i != q.correctIndex) expect(q.judge(i), isFalse);
    }
  });

  testWidgets('入口可进入第五章概念关，并答对第一题', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: buildSubjectEntry(
          expandPractice: true,
          userId: UserId('test-student'),
          storage: unlockedPhysicsStorage(UserId('test-student')),
          subject: SubjectCode.physics,
          learnData: Future.value(const {}),
          onExit: () {},
        ),
      ),
    );
    const label = '第五章 概念关：透镜的会聚与发散';
    await tester.dragUntilVisible(
      find.text(label),
      find.byType(ListView),
      const Offset(0, -100),
      maxIteration: 400,
    );
    await tester.ensureVisible(find.text(label));
    await tester.pump();
    await tester.tap(find.text(label));
    await tester.pumpAndSettle();
    // PH-IN-110：概念关改成光线实验台（把透镜放进光路）。
    expect(find.byType(LensBenchPage), findsOneWidget);
    await tester.tap(find.byKey(const Key('lensbench-card-convex')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('lensbench-check')));
    await tester.pump();
    expect(find.byKey(const Key('lensbench-next')), findsOneWidget);
  });

  testWidgets('选错给出追问，且只能作答一次', (tester) async {
    await tester.pumpWidget(MaterialApp(home: Ch05LensConceptPage(level: ch05LensConceptLevel)));
    expect(find.textContaining('第 1 / 5 题'), findsOneWidget);

    final q = ch05LensConceptQuestions.first;
    final wrong = [
      for (var i = 0; i < q.options.length; i++)
        if (i != q.correctIndex) i,
    ].first;
    await tester.tap(find.byKey(Key('ch5s1-option-$wrong')));
    await tester.pump();
    expect(find.text(ch05LensConceptLevel.wrongFeedback), findsOneWidget);

    await tester.tap(
      find.byKey(Key('ch5s1-option-${q.correctIndex}')),
      warnIfMissed: false,
    );
    await tester.pump();
    expect(find.text(ch05LensConceptLevel.correctFeedback), findsNothing);
    expect(find.text('下一题'), findsOneWidget);
  });
}
