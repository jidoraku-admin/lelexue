import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/lesson_catalog.dart';
import 'package:lelexue_english/domain/progress.dart';
import 'package:lelexue_english/ui/lesson_list_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const emptyLesson = Lesson(number: 1, steps: []);

  test('闯关记录：去重并随 json 往返', () {
    final p = Progress()
      ..markChallenged(2)
      ..markChallenged(2);
    expect(p.challenged, [2]);
    final back = Progress.fromJson(p.toJson());
    expect(back.hasChallenged(2), isTrue);
    expect(back.hasChallenged(1), isFalse);
    expect(Progress().toJson().containsKey('challenged'), isFalse);
  });

  test('三盏灯：学、练、闯各自独立亮灯', () {
    final p = Progress();
    var l = lessonLights(p, emptyLesson);
    expect([l.learn, l.practice, l.challenge], [false, false, false]);
    p.markLearned(1);
    p.markChallenged(1);
    l = lessonLights(p, emptyLesson);
    expect([l.learn, l.practice, l.challenge], [true, false, true]);
    expect(l.litCount, 2);
  });

  testWidgets('课站点显示学、玩、小测三盏灯', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      const MaterialApp(
        home: LessonListPage(assetPath: 'assets/data/pep/unit1.json'),
      ),
    );
    await tester.pumpAndSettle();
    for (var n = 1; n <= 3; n++) {
      final lights = find.byKey(ValueKey<String>('lights-$n'));
      await tester.scrollUntilVisible(lights, 200);
      expect(lights, findsOneWidget);
      for (final t in ['学', '玩', '小测']) {
        expect(
          find.descendant(of: lights, matching: find.text(t)),
          findsOneWidget,
        );
      }
    }
  });
}
