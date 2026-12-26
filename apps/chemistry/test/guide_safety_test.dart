import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/chemistry_guide.dart';
import 'package:lelexue_chemistry/content/question.dart';
import 'package:lelexue_chemistry/scoring/chemistry_scoring.dart';
import 'package:lelexue_chemistry/slices/quiz_page.dart';
import 'package:lelexue_chemistry/slices/u1_drop_select/u1_drop_select_page.dart';
import 'package:shared/core/core.dart';

import 'unit1_fixture.dart';

final u1DropQuestions = loadU1DropFixture();

const _questions = [
  Question(
    id: 'safety-q1',
    knowledgePointId: 'chemistry.g9.v1.u01.k001',
    level: 1,
    prompt: '安全测试题干一',
    options: ['甲', '乙'],
    answerIndex: 0,
    explanation: '原理一',
  ),
  Question(
    id: 'safety-q2',
    knowledgePointId: 'chemistry.g9.v1.u01.k001',
    level: 1,
    prompt: '安全测试题干二',
    options: ['丙', '丁'],
    answerIndex: 0,
    explanation: '原理二',
  ),
];

void main() {
  setUpAll(installGuideFixture);
  testWidgets('烧杯固定安全提示在练习页每一题都显示（答题前后）', (tester) async {
    final scoring = ChemistryScoring(userId: UserId('test-user'));
    await tester.pumpWidget(
      MaterialApp(
        home: QuizPage(
          title: '测试',
          questions: _questions,
          scoring: scoring,
          experiment: true,
        ),
      ),
    );

    expect(find.byKey(const Key('guide-safety')), findsOneWidget);
    expect(find.text('向导提醒：$guideSafetyLine'), findsOneWidget);

    await tester.tap(find.text('甲'));
    await tester.pump();
    expect(find.text('向导提醒：$guideSafetyLine'), findsOneWidget);
    await tester.tap(find.text('下一题'));
    await tester.pump();

    expect(find.byKey(const Key('guide-safety')), findsOneWidget);
  });

  testWidgets('下落选择页同样显示烧杯固定安全提示', (tester) async {
    final scoring = ChemistryScoring(userId: UserId('test-user'));
    await tester.pumpWidget(
      MaterialApp(
        home: U1DropSelectPage(scoring: scoring, questions: u1DropQuestions),
      ),
    );

    expect(find.text('向导提醒：$guideSafetyLine'), findsOneWidget);
  });

  testWidgets('安全操作答错：给原理解释与向导鼓励，不扣分，安全提示仍在', (tester) async {
    final scoring = ChemistryScoring(userId: UserId('test-user'));
    await tester.pumpWidget(
      MaterialApp(
        home: QuizPage(
          title: '测试',
          questions: _questions,
          scoring: scoring,
          experiment: true,
        ),
      ),
    );

    await tester.tap(find.text('乙'));
    await tester.pump();

    expect(find.text('原理一'), findsOneWidget);
    expect(find.byKey(const Key('guide-wrong')), findsOneWidget);
    expect(find.text('向导：$guideWrongLine'), findsOneWidget);
    expect(find.text('向导提醒：$guideSafetyLine'), findsOneWidget);
    expect(find.textContaining('扣'), findsNothing);
  });

  testWidgets('普通题页不显示实验向导提醒，答错给与题相关的反馈', (tester) async {
    final scoring = ChemistryScoring(userId: UserId('test-user'));
    await tester.pumpWidget(
      MaterialApp(
        home: QuizPage(title: '测试', questions: _questions, scoring: scoring),
      ),
    );
    expect(find.byKey(const Key('guide-safety')), findsNothing);
    await tester.tap(find.text('乙'));
    await tester.pump();
    expect(find.byKey(const Key('guide-wrong')), findsOneWidget);
    expect(find.text('向导：$guideWrongLine'), findsNothing);
  });
}
