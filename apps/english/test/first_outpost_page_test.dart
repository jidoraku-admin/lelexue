import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/choose_question.dart';
import 'package:lelexue_english/domain/first_outpost.dart';
import 'package:lelexue_english/ui/first_outpost_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart' show Mascot;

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

  testWidgets('EN-T-400：点亮后是统一结算页，有乐乐、星级、下一步', (tester) async {
    await tester.pumpWidget(host(const FirstOutpostPage(questions: [q])));
    await tester.tap(find.byKey(const Key('fo-option-0')));
    await tester.pump();
    expect(find.byKey(const Key('fo-lit')), findsOneWidget);
    expect(find.byType(Mascot), findsOneWidget);
    expect(find.byIcon(Icons.star_rounded), findsWidgets);
    expect(find.textContaining('一组'), findsOneWidget);
    expect(find.text('这一局学到了什么'), findsOneWidget);
  });

  testWidgets('没有题目时显示空态', (tester) async {
    await tester.pumpWidget(host(const FirstOutpostPage(questions: [])));
    expect(find.byKey(const Key('fo-empty')), findsOneWidget);
  });
}
