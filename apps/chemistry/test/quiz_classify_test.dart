import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/question.dart';
import 'package:lelexue_chemistry/scoring/chemistry_scoring.dart';
import 'package:lelexue_chemistry/slices/quiz_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';

const _q = Question(
  id: 'cls-1',
  knowledgePointId: 'chemistry.g9.v1.u01.k001',
  level: 2,
  prompt: '哪个是化学变化？',
  options: ['冰融化', '铁生锈', '水蒸发'],
  answerIndex: 1,
  explanation: '铁生锈生成了新物质。',
);

Future<void> _open(WidgetTester tester, Question q) async {
  await tester.pumpWidget(
    MaterialApp(
      home: QuizPage(
        title: 't',
        questions: [q],
        scoring: ChemistryScoring(userId: UserId('u')),
      ),
    ),
  );
}

Future<void> _place(WidgetTester tester, List<bool> yes) async {
  for (var i = 0; i < yes.length; i++) {
    final k = Key('classify-${yes[i] ? 'yes' : 'no'}-$i');
    await tester.ensureVisible(find.byKey(k));
    await tester.tap(find.byKey(k));
    await tester.pump();
  }
  final submit = find.byKey(const Key('classify-submit'));
  await tester.ensureVisible(submit);
  await tester.tap(submit);
  await tester.pump();
}

void main() {
  testWidgets('2★ 应用档是分类：放对才答对', (tester) async {
    await _open(tester, _q);
    expect(find.byKey(const Key('classify-hint')), findsOneWidget);
    await _place(tester, [false, true, false]);
    expect(find.text('查看结果'), findsOneWidget);
    expect(find.textContaining('再想想'), findsNothing);
  });

  testWidgets('2★ 应用档分类玩法画面 golden（C-IN-81 ⑦）', (tester) async {
    await _open(tester, _q);
    await tester.pump();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/quiz_classify_tier.png'),
    );
  });

  testWidgets('2★ 分类放错：给出正确答案', (tester) async {
    await _open(tester, _q);
    await _place(tester, [true, true, false]);
    expect(find.textContaining('再想想'), findsOneWidget);
  });

  const q3 = Question(
    id: 'e3',
    knowledgePointId: 'chemistry.g9.v1.u01.k001',
    level: 3,
    prompt: 'p',
    options: ['冰融化', '铁生锈', '水蒸发'],
    answerIndex: 1,
    explanation: 'e',
  );

  testWidgets('3★ 迁移档是排除法：剩下正确项才算对', (tester) async {
    await _open(tester, q3);
    expect(find.byKey(const Key('eliminate-hint')), findsOneWidget);
    await tester.tap(find.byKey(const Key('eliminate-card-0')));
    await tester.pump();
    final submit = find.byKey(const Key('eliminate-submit'));
    await tester.tap(find.byKey(const Key('eliminate-card-2')));
    await tester.pump();
    await tester.tap(submit);
    await tester.pump();
    expect(find.text('查看结果'), findsOneWidget);
    expect(find.textContaining('再想想'), findsNothing);
  });

  testWidgets('3★ 迁移档排除法玩法画面 golden（C-IN-81 ⑦）', (tester) async {
    await _open(tester, q3);
    await tester.tap(find.byKey(const Key('eliminate-card-0')));
    await tester.pump();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/quiz_eliminate_tier.png'),
    );
  });

  testWidgets('3★ 排除错了：给出正确答案', (tester) async {
    await _open(tester, q3);
    await tester.tap(find.byKey(const Key('eliminate-card-1')));
    await tester.tap(find.byKey(const Key('eliminate-card-2')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('eliminate-submit')));
    await tester.pump();
    expect(find.textContaining('再想想'), findsOneWidget);
  });

  testWidgets('1★ 仍是选择题', (tester) async {
    await _open(
      tester,
      const Question(
        id: 'c1',
        knowledgePointId: 'chemistry.g9.v1.u01.k001',
        level: 1,
        prompt: 'p',
        options: ['a', 'b'],
        answerIndex: 0,
        explanation: 'e',
      ),
    );
    expect(find.byKey(const Key('classify-hint')), findsNothing);
  });
}
