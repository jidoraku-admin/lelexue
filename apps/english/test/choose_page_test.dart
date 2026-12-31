import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/choose_question.dart';
import 'package:lelexue_english/ui/choose_page.dart';
import 'package:material_ui/material_ui.dart';

List<ChooseQuestion> _bank() => parseChooseBank(
  File('assets/data/pep/question_bank/unit1_choose.json').readAsStringSync(),
);

void main() {
  test('题库可解析，答案索引在选项范围内', () {
    final qs = _bank();
    expect(qs, isNotEmpty);
    for (final q in qs) {
      expect(q.answerIndex, inInclusiveRange(0, q.options.length - 1));
    }
  });

  test('结构不合格的题目被跳过', () {
    final qs = parseChooseBank(
      '{"questions":[{"id":"x","itemType":"choose","stem":{},'
      '"options":[{"text":"a"}],"answer":{"kind":"choice","index":0}}]}',
    );
    expect(qs, isEmpty);
  });

  testWidgets('答题、反馈、下一题、完成得分', (tester) async {
    final qs = _bank().take(2).toList();
    int? finished;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChoosePage(questions: qs, onFinished: (s, t) => finished = s),
        ),
      ),
    );
    await tester.tap(find.byKey(Key('ch-option-${qs[0].answerIndex}')));
    await tester.pump();
    expect(find.text('答对了！'), findsOneWidget);
    await tester.tap(find.byKey(const Key('chp-next')));
    await tester.pump();
    expect(find.text('第 2 / 2 题'), findsOneWidget);

    final wrong = (qs[1].answerIndex + 1) % qs[1].options.length;
    await tester.tap(find.byKey(Key('ch-option-$wrong')));
    await tester.pump();
    expect(find.textContaining('再想想'), findsOneWidget);
    await tester.tap(find.byKey(const Key('chp-next')));
    await tester.pump();
    expect(finished, 1);
    expect(find.byKey(const Key('chp-done')), findsOneWidget);
    // 统一结算页（EN-T-400）：下一步、回到课
    expect(find.textContaining('一组'), findsOneWidget);
    expect(find.text('回到课'), findsOneWidget);
  });

  testWidgets('答错后可改选重试，重试答对不加分（EN-T-490 ③）', (tester) async {
    final qs = _bank().take(1).toList();
    int? finished;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChoosePage(questions: qs, onFinished: (s, t) => finished = s),
        ),
      ),
    );
    final wrong = (qs[0].answerIndex + 1) % qs[0].options.length;
    await tester.tap(find.byKey(Key('ch-option-$wrong')));
    await tester.pump();
    expect(find.textContaining('改选别的答案'), findsOneWidget);
    await tester.tap(find.byKey(Key('ch-option-${qs[0].answerIndex}')));
    await tester.pump();
    expect(find.text('答对了！'), findsOneWidget);
    await tester.tap(find.byKey(const Key('chp-next')));
    await tester.pump();
    expect(finished, 0);
  });

  testWidgets('结算「这一局学到了什么」列正确答案而不是题干（EN-T-490）', (tester) async {
    final qs = _bank().where((q) => q.explanation.isNotEmpty).take(2).toList();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChoosePage(questions: qs, onFinished: (s, t) {}),
        ),
      ),
    );
    for (final q in qs) {
      await tester.tap(find.byKey(Key('ch-option-${q.answerIndex}')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('chp-next')));
      await tester.pump();
    }
    await tester.tap(find.text('这一局学到了什么'));
    await tester.pumpAndSettle();
    expect(find.text(qs[0].options[qs[0].answerIndex]), findsWidgets);
    expect(find.text(qs[0].stem), findsNothing);
  });
}
