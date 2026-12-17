import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'guides_fixture.dart';

import 'package:lelexue_chemistry/content/chemistry_guide.dart';
import 'package:lelexue_chemistry/content/question.dart';
import 'package:lelexue_chemistry/scoring/chemistry_scoring.dart';
import 'package:lelexue_chemistry/slices/quiz_page.dart';
import 'package:shared/core/core.dart';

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
  setUpAll(useRealGuides);
  testWidgets('开场台词只在第一题显示，答错后显示出错台词，通关后显示通关台词', (tester) async {
    final scoring = ChemistryScoring(userId: UserId('test-user'));
    await tester.pumpWidget(
      MaterialApp(
        home: QuizPage(title: '测试', questions: _questions, scoring: scoring),
      ),
    );

    expect(find.byKey(const Key('guide-opening')), findsOneWidget);
    expect(find.text('向导：$guideOpeningLine'), findsOneWidget);

    // 第一题答错：出错台词出现。
    await tester.tap(find.text('乙'));
    await tester.pump();
    expect(find.byKey(const Key('guide-wrong')), findsOneWidget);
    await tester.tap(find.text('下一题'));
    await tester.pump();

    // 第二题：开场台词不再显示，答对后没有出错台词。
    expect(find.byKey(const Key('guide-opening')), findsNothing);
    await tester.tap(find.text('丙'));
    await tester.pump();
    expect(find.byKey(const Key('guide-wrong')), findsNothing);
    await tester.tap(find.text('查看结果'));
    await tester.pump();

    expect(find.text('向导：$guideClearedLine'), findsOneWidget);
  });

  testWidgets('可以替换为氧博士的开场与通关台词', (tester) async {
    final scoring = ChemistryScoring(userId: UserId('test-user'));
    await tester.pumpWidget(
      MaterialApp(
        home: QuizPage(
          title: '测试',
          questions: _questions,
          scoring: scoring,
          guideOpening: unitGuideOpening(2),
          guideCleared: unitGuideCleared(2),
        ),
      ),
    );
    expect(find.text('向导：${unitGuideOpening(2)}'), findsOneWidget);
    await tester.tap(find.text('甲'));
    await tester.pump();
    await tester.tap(find.text('下一题'));
    await tester.pump();
    await tester.tap(find.text('丙'));
    await tester.pump();
    await tester.tap(find.text('查看结果'));
    await tester.pump();
    expect(find.text('向导：${unitGuideCleared(2)}'), findsOneWidget);
  });
}
