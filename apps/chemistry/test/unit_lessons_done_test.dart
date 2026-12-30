import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/unit_lessons_done.dart';
import 'package:material_ui/material_ui.dart';

// C-IN-103：单元页「已完成 N / M 课」。0 课、部分、全部学完三种。
LessonDoneFlags _lesson({
  bool learned = false,
  bool practiced = false,
  bool challenged = false,
  bool hasChallenge = true,
}) => LessonDoneFlags(
  hasLearn: true,
  learned: learned,
  practiced: practiced,
  hasChallenge: hasChallenge,
  challenged: challenged,
);

Future<void> _show(WidgetTester tester, int done, int total) =>
    tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: UnitLessonsDone(done: done, total: total),
        ),
      ),
    );

void main() {
  final all = _lesson(learned: true, practiced: true, challenged: true);

  test('学完且练到 1★ 就算完成一课；闯不影响完成', () {
    expect(all.done, isTrue);
    expect(_lesson(learned: true, practiced: true).done, isTrue);
    expect(_lesson(learned: true, challenged: true).done, isFalse);
    expect(_lesson(practiced: true, challenged: true).done, isFalse);
    expect(
      _lesson(learned: true, practiced: true, hasChallenge: false).done,
      isTrue,
    );
    // 没有学内容的课只看练。
    expect(
      const LessonDoneFlags(
        hasLearn: false,
        learned: false,
        practiced: true,
        hasChallenge: false,
        challenged: false,
      ).done,
      isTrue,
    );
  });

  testWidgets('0 课', (tester) async {
    final flags = [_lesson(), _lesson(), _lesson()];
    await _show(tester, lessonsDoneCount(flags), flags.length);
    expect(find.text('已完成 0 / 3 课'), findsOneWidget);
  });

  testWidgets('部分', (tester) async {
    final flags = [
      all,
      _lesson(learned: true),
      _lesson(),
      _lesson(learned: true, practiced: true),
    ];
    await _show(tester, lessonsDoneCount(flags), flags.length);
    expect(find.text('已完成 2 / 4 课'), findsOneWidget);
  });

  testWidgets('全部学完', (tester) async {
    final flags = [all, all, all];
    await _show(tester, lessonsDoneCount(flags), flags.length);
    expect(find.text('已完成 3 / 3 课'), findsOneWidget);
    // 只说已学：不出现倒计时、落后、排名类字样。
    expect(find.textContaining('还差'), findsNothing);
    expect(find.textContaining('落后'), findsNothing);
    expect(find.textContaining('排名'), findsNothing);
  });

  testWidgets('没有课时不显示', (tester) async {
    await _show(tester, 0, 0);
    expect(find.textContaining('已完成'), findsNothing);
  });
}
