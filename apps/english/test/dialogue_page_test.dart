import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/dialogue_question.dart';
import 'package:lelexue_english/ui/dialogue_page.dart';
import 'package:material_ui/material_ui.dart';

List<DialogueQuestion> _bank() => parseDialogueBank(
  File('assets/data/pep/question_bank/unit1_complete_dialogue.json')
      .readAsStringSync(),
);

String _one(String stem) =>
    '{"questions":[{"id":"x","itemType":"complete_dialogue","level":2,'
    '"stem":{"text":"$stem"},"options":[{"text":"a"}],'
    '"answer":{"kind":"choice","index":0}}]}';

void main() {
  test('题库可解析，题干拆出空位前后，答案索引在范围内', () {
    final qs = _bank();
    expect(qs, isNotEmpty);
    for (final q in qs) {
      expect(q.lineBefore, isNotEmpty);
      expect(q.answerIndex, inInclusiveRange(0, q.options.length - 1));
    }
  });

  test('没有空位或有多个空位的题目被跳过', () {
    expect(parseDialogueBank(_one('A: Hi')), isEmpty);
    expect(parseDialogueBank(_one('A: ____ ____')), isEmpty);
  });

  testWidgets('答题、反馈、下一题、完成得分', (tester) async {
    final qs = _bank().take(2).toList();
    int? finished;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DialoguePage(questions: qs, onFinished: (s, t) => finished = s),
        ),
      ),
    );
    await tester.tap(find.byKey(Key('dl-option-${qs[0].answerIndex}')));
    await tester.pump();
    expect(find.text('答对了！'), findsOneWidget);
    await tester.tap(find.byKey(const Key('dlp-next')));
    await tester.pump();
    expect(find.text('第 2 / 2 题'), findsOneWidget);

    final wrong = (qs[1].answerIndex + 1) % qs[1].options.length;
    await tester.tap(find.byKey(Key('dl-option-$wrong')));
    await tester.pump();
    expect(find.textContaining('再想想'), findsOneWidget);
    await tester.tap(find.byKey(const Key('dlp-next')));
    await tester.pump();
    expect(finished, 1);
    expect(find.byKey(const Key('dlp-done')), findsOneWidget);
    // 统一结算页（EN-T-400）：下一步、回到课
    expect(find.textContaining('一组'), findsOneWidget);
    expect(find.text('回到课'), findsOneWidget);
  });

  testWidgets('答错后可改选重试，有提示，且不再加分', (tester) async {
    final qs = _bank().take(1).toList();
    int? finished;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DialoguePage(questions: qs, onFinished: (s, t) => finished = s),
        ),
      ),
    );
    final wrong = (qs[0].answerIndex + 1) % qs[0].options.length;
    await tester.tap(find.byKey(Key('dl-option-$wrong')));
    await tester.pump();
    expect(find.textContaining('可以改选别的答案再试一次'), findsOneWidget);
    await tester.tap(find.byKey(Key('dl-option-${qs[0].answerIndex}')));
    await tester.pump();
    expect(find.text('答对了！'), findsOneWidget);
    await tester.tap(find.byKey(const Key('dlp-next')));
    await tester.pump();
    expect(finished, 0);
  });
}
