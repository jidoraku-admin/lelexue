import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/domain/lesson_learn.dart';
import 'package:lelexue_chinese/ui/learn_page.dart';
import 'package:material_ui/material_ui.dart';

const _l1 = LessonLearn(lesson: 1, title: '一', screens: [], keyPoints: ['甲']);
const _l2 = LessonLearn(lesson: 2, title: '二', screens: [], keyPoints: ['乙']);

Widget _book(Set<int> learned) => MaterialApp(
  home: KnowledgeCardBookPage(
    lessons: const [_l1, _l2],
    learned: learned.contains,
  ),
);

void main() {
  testWidgets('集齐本单元全部课的卡才显示徽记', (t) async {
    await t.pumpWidget(_book({1}));
    expect(find.byKey(const ValueKey('card-1')), findsOneWidget);
    expect(find.byKey(const ValueKey('cards-badge')), findsNothing);
    await t.pumpWidget(_book({1, 2}));
    expect(find.byKey(const ValueKey('cards-badge')), findsOneWidget);
  });
}
