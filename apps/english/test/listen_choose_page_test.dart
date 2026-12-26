import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/listen_choose_question.dart';
import 'package:lelexue_english/ui/listen_choose_page.dart';
import 'package:material_ui/material_ui.dart';

List<ListenChooseQuestion> _bank() => parseListenChooseBank(
  File('assets/data/pep/question_bank/unit1_listen_choose.json')
      .readAsStringSync(),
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
    final qs = parseListenChooseBank(
      '{"questions":[{"id":"x","itemType":"listen_choose","stem":{"text":"t"},'
      '"options":[{"text":"a"}],"answer":{"kind":"choice","index":0}}]}',
    );
    expect(qs, isEmpty);
  });

  testWidgets('答题、反馈、下一题、完成得分', (tester) async {
    final qs = _bank().take(2).toList();
    final spoken = <String>[];
    int? finished;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListenChoosePage(
            questions: qs,
            onSpeak: (k, r) => spoken.add(k),
            onFinished: (s, t) => finished = s,
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('lc-play')));
    await tester.pump();
    expect(spoken, [qs[0].audio]);

    await tester.tap(find.byKey(Key('lc-option-${qs[0].answerIndex}')));
    await tester.pump();
    expect(find.text('答对了！'), findsOneWidget);
    await tester.tap(find.byKey(const Key('lcp-next')));
    await tester.pump();
    expect(find.text('第 2 / 2 题'), findsOneWidget);
    expect(find.text('播放（还可听 2 次）'), findsOneWidget);

    final wrong = (qs[1].answerIndex + 1) % qs[1].options.length;
    await tester.tap(find.byKey(Key('lc-option-$wrong')));
    await tester.pump();
    expect(find.textContaining('再想想'), findsOneWidget);
    await tester.tap(find.byKey(const Key('lcp-next')));
    await tester.pump();
    expect(finished, 1);
    expect(find.byKey(const Key('lcp-done')), findsOneWidget);
  });

  testWidgets('答错后可改选重试，有提示，且不再加分', (tester) async {
    final qs = _bank().take(1).toList();
    int? finished;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListenChoosePage(
            questions: qs,
            onSpeak: (k, r) {},
            onFinished: (s, t) => finished = s,
          ),
        ),
      ),
    );
    final wrong = (qs[0].answerIndex + 1) % qs[0].options.length;
    await tester.tap(find.byKey(Key('lc-option-$wrong')));
    await tester.pump();
    expect(find.textContaining('可以改选别的答案再试一次'), findsOneWidget);
    await tester.tap(find.byKey(Key('lc-option-${qs[0].answerIndex}')));
    await tester.pump();
    expect(find.text('答对了！'), findsOneWidget);
    await tester.tap(find.byKey(const Key('lcp-next')));
    await tester.pump();
    expect(finished, 0);
  });
}
