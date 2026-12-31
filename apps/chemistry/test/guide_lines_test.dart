import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/chemistry_guide.dart';
import 'package:lelexue_chemistry/content/question.dart';
import 'package:lelexue_chemistry/scoring/chemistry_scoring.dart';
import 'package:lelexue_chemistry/slices/quiz_page.dart';
import 'package:shared/core/core.dart';
import 'package:shared/widgets/widgets.dart';

import 'unit1_fixture.dart';

const _questions = [
  Question(
    id: 'guide-q1',
    knowledgePointId: 'chemistry.g9.v1.u01.k001',
    level: 1,
    prompt: '测试题干一',
    options: ['甲', '乙'],
    answerIndex: 0,
    explanation: '原理一',
  ),
  Question(
    id: 'guide-q2',
    knowledgePointId: 'chemistry.g9.v1.u01.k001',
    level: 1,
    prompt: '测试题干二',
    options: ['丙', '丁'],
    answerIndex: 0,
    explanation: '原理二',
  ),
];

void main() {
  setUpAll(installGuideFixture);
  testWidgets('开场台词只在第一题显示，答错后显示出错台词，通关后显示通关台词', (tester) async {
    final scoring = ChemistryScoring(userId: UserId('test-user'));
    await tester.pumpWidget(
      MaterialApp(
        home: QuizPage(title: '测试', questions: _questions, scoring: scoring),
      ),
    );

    // 作答前只有鼓励，不提示方法（方法一说等于说了答案）。
    expect(find.byKey(const Key('guide-opening')), findsOneWidget);
    expect(find.text('向导：慢慢看题，选一个你觉得对的答案。'), findsOneWidget);
    expect(find.text('向导：$guideOpeningLine'), findsNothing);

    // 第一题答错：只留一句出错台词（不再叠一句与做题无关的开场白）。
    await tester.tap(find.text('乙'));
    await tester.pump();
    expect(find.text('向导：$guideOpeningLine'), findsNothing);
    expect(find.byKey(const Key('guide-wrong')), findsOneWidget);
    expect(find.textContaining('向导：'), findsOneWidget);
    await tester.tap(find.text('下一题'));
    await tester.pump();

    // 第二题：又回到只有鼓励，答对后没有出错台词。
    expect(find.text('向导：$guideOpeningLine'), findsNothing);
    await tester.tap(find.text('丙'));
    await tester.pump();
    expect(find.byKey(const Key('guide-wrong')), findsNothing);
    await tester.tap(find.text('查看结果'));
    await tester.pump();

    expect(find.textContaining('还有 1 处没一次答对'), findsOneWidget);
  });

  testWidgets('可以替换为氧博士的开场与通关台词', (tester) async {
    final scoring = ChemistryScoring(userId: UserId('test-user'));
    await tester.pumpWidget(
      MaterialApp(
        home: QuizPage(
          title: '测试',
          questions: _questions,
          scoring: scoring,
          guideOpening: unit2OpeningLine,
          guideCleared: unit2ClearedLine,
        ),
      ),
    );
    expect(find.text('向导：$unit2OpeningLine'), findsNothing);
    await tester.tap(find.text('乙'));
    await tester.pump();
    expect(find.text('向导：$unit2OpeningLine'), findsNothing);
    await tester.tap(find.text('下一题'));
    await tester.pump();
    await tester.tap(find.text('丙'));
    await tester.pump();
    await tester.tap(find.text('查看结果'));
    await tester.pump();
    // 第一题答错了，通关台词不出（出「还有 1 处没一次答对」）；全对时才出通关台词。
    expect(find.text('向导：$unit2ClearedLine'), findsNothing);
    expect(find.textContaining('还有 1 处没一次答对'), findsOneWidget);
  });

  testWidgets('全部一次答对：结算页出氧博士的通关台词', (tester) async {
    final scoring = ChemistryScoring(userId: UserId('test-user'));
    await tester.pumpWidget(
      MaterialApp(
        home: QuizPage(
          title: '测试',
          questions: _questions,
          scoring: scoring,
          guideCleared: unit2ClearedLine,
        ),
      ),
    );
    await tester.tap(find.text('甲'));
    await tester.pump();
    await tester.tap(find.text('下一题'));
    await tester.pump();
    await tester.tap(find.text('丙'));
    await tester.pump();
    await tester.tap(find.text('查看结果'));
    await tester.pump();
    expect(find.text('向导：$unit2ClearedLine'), findsOneWidget);
  });

  testWidgets(
    '通关结算页能看到乐乐、星级、「返回」（即结算页的下一步按钮，无后续时 nextLabel 为返回），点开「学到了什么」看讲解',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(500, 1600));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final scoring = ChemistryScoring(userId: UserId('test-user'));
      await tester.pumpWidget(
        MaterialApp(
          home: QuizPage(title: '测试', questions: _questions, scoring: scoring),
        ),
      );
      await tester.tap(find.text('乙'));
      await tester.pump();
      await tester.tap(find.text('下一题'));
      await tester.pump();
      await tester.tap(find.text('丙'));
      await tester.pump();
      await tester.tap(find.text('查看结果'));
      await tester.pump();

      expect(find.byType(Mascot), findsOneWidget);
      expect(find.byType(LxStars), findsOneWidget);
      // 1/2 题 = 50%，到了 1★，主按钮是前进（回到课程），另一个是「再玩一组」。
      expect(find.text('回到课程'), findsOneWidget);
      expect(find.text('再玩一组'), findsOneWidget);
      expect(find.text('原理一'), findsNothing);
      // 决定 0094 补充：结算页 golden 图，证明乐乐、星级、学到了什么、返回已渲染。
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/quiz_settlement.png'),
      );
      await tester.tap(find.text('错题：测试题干一'));
      await tester.pump();
      expect(find.text('原理一'), findsOneWidget);
    },
  );
}
