import 'package:flutter_test/flutter_test.dart';
import 'support/unlocked_storage.dart';
import 'package:lelexue_chemistry/slices/lesson_lights.dart';
import 'package:material_ui/material_ui.dart';

Widget _wrap(bool open) => MaterialApp(
  home: Scaffold(
    body: LessonLights(
      lessonId: 'u01.l1',
      learned: true,
      practiced: false,
      challenged: false,
      challengeOpen: open,
    ),
  ),
);

void main() {
  testWidgets('没有闯的课不画闯灯（0081 第 17 条）', (tester) async {
    await tester.pumpWidget(_wrap(false));
    expect(lightOn('u01.l1', 'learn'), findsOneWidget);
    expect(lightOff('u01.l1', 'practice'), findsOneWidget);
    expect(find.textContaining('闯'), findsNothing);
    expect(
      find.byKey(const Key('chem-lesson-u01.l1-light-challenge')),
      findsNothing,
    );
  });

  testWidgets('有闯的课画闯灯', (tester) async {
    await tester.pumpWidget(_wrap(true));
    expect(lightOff('u01.l1', 'challenge'), findsOneWidget);
  });

  testWidgets('点灯：能进就进对应环节，不能进显示一行提示（C-IN-170）', (tester) async {
    final hits = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LessonLights(
            lessonId: 'u01.l1',
            learned: false,
            practiced: false,
            challenged: false,
            challengeOpen: true,
            onLearn: () => hits.add('learn'),
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('chem-lesson-u01.l1-light-learn-tap')));
    expect(hits, ['learn']);
    await tester.tap(find.byKey(const Key('chem-lesson-u01.l1-light-practice-tap')));
    await tester.pump();
    expect(find.text('先学完再练'), findsOneWidget);
    await tester.tap(find.byKey(const Key('chem-lesson-u01.l1-light-challenge-tap')));
    await tester.pump();
    expect(find.text('先练再闯'), findsOneWidget);
  });

  testWidgets('点练灯、闯灯可进入', (tester) async {
    final hits = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LessonLights(
            lessonId: 'u01.l1',
            learned: true,
            practiced: true,
            challenged: false,
            challengeOpen: true,
            onPractice: () => hits.add('practice'),
            onChallenge: () => hits.add('challenge'),
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('chem-lesson-u01.l1-light-practice-tap')));
    await tester.tap(find.byKey(const Key('chem-lesson-u01.l1-light-challenge-tap')));
    expect(hits, ['practice', 'challenge']);
  });

  testWidgets('灯没亮时在灯下写明还差什么（练优先，其次闯）', (tester) async {
    var tapped = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LessonLights(
            lessonId: 'u01.l1',
            learned: true,
            practiced: false,
            challenged: false,
            challengeOpen: true,
            practiceNeed: '「练」点亮条件：本课 1★ 的知识点都答对达标，现在 1/3，还差：',
            practiceMissing: [
              MissingPoint(label: '空气里最多的气体', onTap: () => tapped++),
            ],
            challengeNeed: '「闯」点亮条件：通关「闯 · 实验配方」',
          ),
        ),
      ),
    );
    expect(find.textContaining('现在 1/3'), findsOneWidget);
    await tester.tap(find.text('空气里最多的气体'));
    expect(tapped, 1);
    expect(find.textContaining('「闯」点亮条件'), findsNothing);
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: LessonLights(
            lessonId: 'u01.l1',
            learned: true,
            practiced: true,
            challenged: false,
            challengeOpen: true,
            challengeNeed: '「闯」点亮条件：通关「闯 · 实验配方」',
          ),
        ),
      ),
    );
    expect(find.textContaining('「闯」点亮条件'), findsOneWidget);
  });
}
