import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/choose_question.dart';
import 'package:lelexue_english/domain/recognize_round.dart';
import 'package:lelexue_english/ui/recognize_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

ChooseQuestion _q(String id, {int answer = 0}) => ChooseQuestion(
  id: id,
  stem: 's',
  options: const ['cat', 'dog', 'pen'],
  answerIndex: answer,
  explanation: '',
);

Widget _app(List<ChooseQuestion> qs, void Function(bool, int, int)? done) =>
    MaterialApp(
      home: Scaffold(
        body: RecognizePage(questions: qs, onFinished: done),
      ),
    );

void main() {
  testWidgets('答对答错都有文字反馈，选中项有状态', (tester) async {
    await tester.pumpWidget(_app([_q('1'), _q('2', answer: 2)], null));
    await tester.tap(find.byKey(const Key('rec-option-0')));
    await tester.pump();
    expect(find.text('答对了！'), findsOneWidget);
    expect(
      tester.widget<ChoiceTile>(find.byKey(const Key('rec-option-0'))).state,
      ChoiceState.correct,
    );
    await tester.pump(
      const Duration(milliseconds: RecognizeRound.correctGlowMs + 10),
    );
    expect(find.byKey(const Key('rec-feedback')), findsNothing);
    await tester.tap(find.byKey(const Key('rec-option-1')));
    await tester.pump();
    expect(find.text('✗ 答错了，正确答案是 pen'), findsOneWidget);
    expect(find.byKey(const Key('rec-wrong-1')), findsOneWidget);
    expect(
      tester.widget<ChoiceTile>(find.byKey(const Key('rec-option-1'))).state,
      ChoiceState.selected,
    );
    await tester.pump(const Duration(milliseconds: 2000));
  });

  testWidgets('答对：锁定选项，渐亮后进入下一题', (tester) async {
    await tester.pumpWidget(_app([_q('1'), _q('2')], null));
    await tester.tap(find.byKey(const Key('rec-option-0')));
    await tester.pump();
    // 作答后不能再点。
    expect(
      tester.widget<ChoiceTile>(find.byKey(const Key('rec-option-1'))).onTap,
      isNull,
    );
    await tester.pump(
      const Duration(milliseconds: RecognizeRound.correctGlowMs + 10),
    );
    expect(find.text('第 2 / 2 题'), findsOneWidget);
  });

  testWidgets('答错：高亮正确答案 1.5 秒后过题；结束回调与结果', (tester) async {
    bool? passed;
    int? correct;
    await tester.pumpWidget(
      _app([_q('1', answer: 2)], (p, c, t) {
        passed = p;
        correct = c;
      }),
    );
    await tester.tap(find.byKey(const Key('rec-option-0')));
    await tester.pump();
    final reveal = tester.widget<ChoiceTile>(
      find.byKey(const Key('rec-option-2')),
    );
    expect(reveal.state, ChoiceState.correct);
    // 提示未结束时仍停留在本题。
    await tester.pump(const Duration(milliseconds: 1000));
    expect(find.byKey(const Key('rec-done')), findsNothing);
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byKey(const Key('rec-done')), findsOneWidget);
    expect(passed, isFalse);
    expect(correct, 0);
  });

  testWidgets('空题库给出提示', (tester) async {
    await tester.pumpWidget(_app(const [], null));
    expect(find.text('暂无看图选词题'), findsOneWidget);
  });
}
