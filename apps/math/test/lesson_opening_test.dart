// MA-44-a：每课的视视开场白与本课匹配；第 1 单元的方块动画不在其他单元播放。
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/unit01/judge.dart';
import 'package:lelexue_math/unit01/unit01_page.dart';
import 'package:lelexue_math/units/lesson_manifest.dart';
import 'package:lelexue_math/units/unit_manifest.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('40 课都有各自的开场白，且互不相同', () {
    final seen = <String>{};
    for (final l in mathLessonManifest) {
      final t = lessonGuideOpening(l.unitNo, l.lessonNo);
      expect(t, isNotNull, reason: '${l.unitNo}-${l.lessonNo}');
      expect(seen.add(t!), isTrue, reason: '重复：$t');
    }
    expect(seen.length, 40);
  });

  test('开场白不串课', () {
    expect(lessonGuideOpening(3, 4), isNot(contains('毫米')));
    expect(lessonGuideOpening(3, 6), isNot(contains('毫米')));
    expect(lessonGuideOpening(4, 6), isNot(contains('过山车')));
    expect(lessonGuideOpening(4, 8), isNot(contains('过山车')));
  });

  testWidgets('第 2 单元 k005 题不播第 1 单元的方块动画，且显示本课开场白', (tester) async {
    final items = [
      const Unit01Item(
        id: 'math.g3.v1.u02.k005',
        game: 'observe_choice',
        prompt: '20 × 3 = ?',
        answer: '60',
        distractors: ['50'],
      ),
    ];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Unit01Page(
            items: items,
            spec: unitSpecFor(2),
            guideOpening: lessonGuideOpening(2, 7),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.byKey(const Key('concept-animation')), findsNothing);
    // 作答前不剧透方法提示；答错后才出现本课开场白里的方法。
    expect(find.text(lessonGuideOpening(2, 7)!), findsNothing);
    await tester.tap(find.byKey(const Key('option-50')));
    await tester.pump();
    expect(find.text(lessonGuideOpening(2, 7)!), findsOneWidget);
  });
}
