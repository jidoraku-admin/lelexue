import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/choice_level_page.dart';
import 'package:lelexue_physics/data/choice_level.dart';
import 'package:material_ui/material_ui.dart';

// PH-IN-15：练习组织（答对自动进下一题、答错排到本组末尾再来一次、小结）。
const _level = ChoiceLevel(
  id: 't',
  title: '测试关',
  correctFeedback: '对',
  wrongFeedback: '再想想',
  questions: [
    ChoiceQuestion('甲', options: ['a', 'b'], correctIndex: 0),
    ChoiceQuestion('乙', options: ['a', 'b'], correctIndex: 0),
  ],
);

void main() {
  testWidgets('先学后练：答对自动进下一题，答错末尾再来一次，小结有「本次学会了」', (t) async {
    await t.pumpWidget(
      MaterialApp(
        home: ChoiceLevelPage(level: _level, onGoLearn: (_) {}),
      ),
    );
    await t.tap(find.byKey(const Key('choice-option-1'))); // 甲答错
    await t.pump();
    expect(find.byKey(const Key('practice-back-to-learn')), findsOneWidget);
    await t.tap(find.text('下一题'));
    await t.pump();
    await t.tap(find.byKey(const Key('choice-option-0'))); // 乙答对
    await t.pump(const Duration(milliseconds: 1300));
    expect(find.text('第 3 / 3 题'), findsOneWidget); // 甲排到末尾
    await t.tap(find.byKey(const Key('choice-option-0')));
    await t.pump(const Duration(milliseconds: 1300));
    expect(find.byKey(const Key('practice-learned')), findsOneWidget);
    expect(find.textContaining('答对 1 / 2'), findsOneWidget);
  });

  testWidgets('无学习入口时行为不变：答对不自动前进', (t) async {
    await t.pumpWidget(const MaterialApp(home: ChoiceLevelPage(level: _level)));
    await t.tap(find.byKey(const Key('choice-option-0')));
    await t.pump(const Duration(seconds: 2));
    expect(find.text('第 1 / 2 题'), findsOneWidget);
  });
}
