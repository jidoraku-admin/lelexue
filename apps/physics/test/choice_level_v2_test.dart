import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/choice_level_page.dart';
import 'package:lelexue_physics/data/choice_level.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import 'support/lamp_texts_fixture.dart';

// PH-IN-28：练习页改用共通 v2 组件（LessonScaffold、ChoiceTile、FeedbackSheet）。
const _level = ChoiceLevel(
  id: 't',
  title: '测试关',
  correctFeedback: '对',
  wrongFeedback: '再想想',
  texts: {
    'progress': '第 {n} / {total} 题',
    'next': '下一题',
    'summary': '答对 {correct} / {total}',
    'goLearn': '先去学',
    'story': '故事',
    'backToLearn': '回到学习',
    'hint': '先想',
  },
  questions: [
    ChoiceQuestion('甲', options: ['a', 'b'], correctIndex: 0),
  ],
);

void main() {
  for (final size in const [Size(390, 844), Size(1280, 800)]) {
    testWidgets('v2 外框与选项卡（${size.width.toInt()} 宽）', (t) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(
        MaterialApp(
          home: ChoiceLevelPage(lampTexts: testLampTexts, level: _level),
        ),
      );
      expect(find.byType(LessonScaffold), findsOneWidget);
      expect(find.byType(PracticeOption), findsNWidgets(2));
      expect(find.byType(FilledButton), findsNothing);
      await t.tap(find.byKey(const Key('choice-option-1')));
      await t.pump();
      expect(find.byType(FeedbackSheet), findsOneWidget);
      expect(find.text('我知道了'), findsOneWidget);
    });

    testWidgets('结算页用统一结算页（${size.width.toInt()} 宽）', (t) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(
        MaterialApp(
          home: ChoiceLevelPage(lampTexts: testLampTexts, level: _level),
        ),
      );
      await t.tap(find.byKey(const Key('choice-option-0')));
      await t.pump();
      await t.tap(find.text('下一题'));
      await t.pump();
      expect(
        find.byType(SettlementLayout).evaluate().length +
            find.byKey(const Key('physics-settlement-wide')).evaluate().length,
        1,
      );
      expect(find.byType(LessonBottomBar), findsOneWidget);
      expect(find.text('一次答对 1 / 1 题'), findsOneWidget);
      expect(find.text('回到课'), findsOneWidget);
    });
  }
}
