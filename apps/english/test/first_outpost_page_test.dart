import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/choose_question.dart';
import 'package:lelexue_english/domain/first_outpost.dart';
import 'package:lelexue_english/ui/first_outpost_page.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  const q = ChooseQuestion(
    id: 'q1',
    stem: 'apple 是什么？',
    options: ['苹果', '香蕉', '橙子'],
    answerIndex: 0,
    explanation: '',
  );

  Widget host(Widget child) => MaterialApp(home: Scaffold(body: child));

  testWidgets('答错两次后只剩两个选项，第三次答对点亮', (tester) async {
    FirstOutpostSession? lit;
    await tester.pumpWidget(
      host(FirstOutpostPage(questions: const [q], onLit: (s) => lit = s)),
    );
    await tester.tap(find.byKey(const Key('fo-option-1')));
    await tester.pump();
    expect(find.byKey(const Key('fo-hint')), findsOneWidget);
    await tester.tap(find.byKey(const Key('fo-option-2')));
    await tester.pump();
    expect(find.byKey(const Key('fo-option-2')), findsNothing);
    await tester.tap(find.byKey(const Key('fo-option-0')));
    await tester.pump();
    expect(find.byKey(const Key('fo-lit')), findsOneWidget);
    expect(lit?.attempts, 3);
  });

  testWidgets('没有题目时显示空态', (tester) async {
    await tester.pumpWidget(host(const FirstOutpostPage(questions: [])));
    expect(find.byKey(const Key('fo-empty')), findsOneWidget);
  });
}
