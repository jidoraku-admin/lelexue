import 'package:flutter_test/flutter_test.dart';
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
    expect(find.text('学 已亮'), findsOneWidget);
    expect(find.text('练 未亮'), findsOneWidget);
    expect(find.textContaining('闯'), findsNothing);
    expect(
      find.byKey(const Key('chem-lesson-u01.l1-light-challenge')),
      findsNothing,
    );
  });

  testWidgets('有闯的课画闯灯', (tester) async {
    await tester.pumpWidget(_wrap(true));
    expect(find.text('闯 未亮'), findsOneWidget);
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
    await tester.tap(find.text('学 未亮'));
    expect(hits, ['learn']);
    await tester.tap(find.text('练 未亮'));
    await tester.pump();
    expect(find.text('先学完再练'), findsOneWidget);
    await tester.tap(find.text('闯 未亮'));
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
    await tester.tap(find.text('练 已亮'));
    await tester.tap(find.text('闯 未亮'));
    expect(hits, ['practice', 'challenge']);
  });
}
