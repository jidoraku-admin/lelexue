import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/passage_question.dart';
import 'package:lelexue_english/ui/passage_page.dart';
import 'package:material_ui/material_ui.dart';

List<PassageQuestion> _bank() => parsePassageBank(
  File('assets/data/pep/question_bank/unit1_judge_passage.json')
      .readAsStringSync(),
);

void main() {
  test('题库可解析，答案索引在范围内', () {
    final qs = _bank();
    expect(qs, isNotEmpty);
    for (final q in qs) {
      expect(q.passage, isNotEmpty);
      expect(q.answerIndex, inInclusiveRange(0, q.options.length - 1));
    }
  });

  test('结构不合格的题目被跳过', () {
    const bad =
        '{"questions":[{"id":"x","itemType":"judge_passage","level":3,'
        '"stem":{"text":"s"},"options":[{"text":"a"}]}]}';
    expect(parsePassageBank(bad), isEmpty);
  });

  testWidgets('答对、答错、完成得分', (tester) async {
    final qs = _bank().take(2).toList();
    final wrong = (qs[1].answerIndex + 1) % qs[1].options.length;
    int? finished;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PassagePage(questions: qs, onFinished: (s, t) => finished = s),
        ),
      ),
    );
    await tester.tap(find.byKey(Key('ps-option-${qs[0].answerIndex}')));
    await tester.pump();
    expect(find.text('答对了！'), findsOneWidget);
    await tester.tap(find.byKey(const Key('psp-next')));
    await tester.pump();
    expect(find.text('第 2 / 2 题'), findsOneWidget);
    await tester.tap(find.byKey(Key('ps-option-$wrong')));
    await tester.pump();
    expect(find.textContaining('再想想'), findsOneWidget);
    await tester.tap(find.byKey(const Key('psp-next')));
    await tester.pump();
    expect(find.byKey(const Key('psp-done')), findsOneWidget);
    // 统一结算页（EN-T-400）：下一步、回到课
    expect(find.textContaining('一组'), findsOneWidget);
    expect(find.text('回到课'), findsOneWidget);
    expect(finished, 1);
  });
}
