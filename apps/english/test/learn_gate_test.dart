import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/lesson_catalog.dart';
import 'package:lelexue_english/domain/progress.dart';
import 'package:lelexue_english/ui/learn_flow_page.dart';
import 'package:lelexue_english/ui/lesson_list_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const lesson = Lesson(number: 1, steps: []);

  group('Progress.learned 序列化（EN-T-244）', () {
    test('往返保留课号', () {
      final p = Progress()..markLearned(2);
      p.markLearned(2);
      final back = Progress.fromJson(p.toJson());
      expect(back.learned, [2]);
      expect(back.hasLearned(2), isTrue);
      expect(back.hasLearned(1), isFalse);
    });

    test('旧数据无 learned 字段：读成空；空时不写出该字段', () {
      final json = Progress().toJson();
      expect(json.containsKey('learned'), isFalse);
      expect(Progress.fromJson(json).learned, isEmpty);
    });
  });

  group('lessonNeedsLearnFirst', () {
    test('有学习内容且未学：需先学', () {
      expect(
        lessonNeedsLearnFirst(
          Progress(),
          lesson,
          hasLearnContent: true,
          unlockAll: false,
        ),
        isTrue,
      );
    });
    test('已学：不再拦', () {
      final p = Progress()..markLearned(1);
      expect(
        lessonNeedsLearnFirst(
          p,
          lesson,
          hasLearnContent: true,
          unlockAll: false,
        ),
        isFalse,
      );
    });
    test('无学习内容或全解锁：不拦', () {
      expect(
        lessonNeedsLearnFirst(
          Progress(),
          lesson,
          hasLearnContent: false,
          unlockAll: false,
        ),
        isFalse,
      );
      expect(
        lessonNeedsLearnFirst(
          Progress(),
          lesson,
          hasLearnContent: true,
          unlockAll: true,
        ),
        isFalse,
      );
    });
  });

  testWidgets('课页：未学时首次点练习进入学习关，学完后返回课页', (tester) async {
    tester.view.physicalSize = const Size(800, 1800); // 单列课页，窗口高一点才建全步骤卡
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      const MaterialApp(
        home: LessonListPage(assetPath: 'assets/data/pep/unit1.json'),
      ),
    );
    await tester.pumpAndSettle();
    final more = find.byKey(const ValueKey<String>('lesson-1'));
    await tester.ensureVisible(more);
    await tester.ensureVisible(more);
    await tester.pump();
    await tester.tap(more);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey<String>('learn-1')), findsOneWidget);
    final step = find.byKey(const ValueKey<String>('practice-1'));
    await tester.ensureVisible(step);
    await tester.pump();
    await tester.ensureVisible(step);
    await tester.pump();
    await tester.tap(step);
    await tester.pumpAndSettle();
    // EN-T-322：从头学先出讲解页，点「学会了」再进分屏学习。
    await tester.ensureVisible(find.text('学会了'));
    await tester.pump();
    await tester.tap(find.text('学会了'));
    await tester.pumpAndSettle();
    expect(find.byType(LearnFlowPage), findsOneWidget);
    await tester.tap(find.byKey(const Key('learn-skip')));
    await tester.pumpAndSettle();
    final done = find.byKey(const Key('learn-complete'));
    await tester.ensureVisible(done);
    await tester.pump();
    await tester.ensureVisible(done);
    await tester.pump();
    await tester.tap(done);
    await tester.pumpAndSettle();
    expect(find.byType(LearnFlowPage), findsNothing);
    // 回到课页（步骤页，仍叠在单元页上面）：「学」卡已打勾。
    expect(find.byKey(const ValueKey<String>('learn-1')), findsOneWidget);
  });
}
