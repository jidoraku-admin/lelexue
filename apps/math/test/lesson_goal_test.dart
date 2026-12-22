// MA-51：学习关第一屏显示本课学习目标；目录缺 goal 时不显示、不报错。
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/learn/learn_data.dart';
import 'package:lelexue_math/learn/learn_page.dart';
import 'package:lelexue_math/units/lesson_manifest.dart';
import 'package:material_ui/material_ui.dart';

const _lesson = LearnLesson('x', [
  LearnScreen(type: 'scene', text: '第一屏'),
  LearnScreen(type: 'keypoints', text: '要点', keyPoints: ['甲']),
]);

Widget _page(String? goal) => MaterialApp(
  home: LearnPage(title: '学', lesson: _lesson, onLearned: () {}, goal: goal),
);

void main() {
  testWidgets('第一屏显示学习目标，翻到下一屏后不再显示', (tester) async {
    await tester.pumpWidget(_page('学完你能说出方块的样子。'));
    expect(find.byKey(const Key('learn-goal')), findsOneWidget);
    expect(find.textContaining('学完你能'), findsOneWidget);
    expect(find.textContaining('🎯'), findsNothing);
    expect(find.byKey(const Key('learn-goal-icon')), findsOneWidget);
    await tester.tap(find.byKey(const Key('learn-next')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('learn-goal')), findsNothing);
  });

  testWidgets('缺目标数据时不显示也不报错', (tester) async {
    await tester.pumpWidget(_page(null));
    expect(find.byKey(const Key('learn-goal')), findsNothing);
    expect(find.text('第一屏'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('第一单元每课有目标，且以「学完你能」开头；目录外返回 null', () {
    for (final l in lessonsOfUnit(1)) {
      expect(lessonGoal(l.unitNo, l.lessonNo), startsWith('学完你能'));
    }
    expect(lessonGoal(99, 1), isNull);
  });
}
