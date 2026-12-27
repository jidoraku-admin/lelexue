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
}
