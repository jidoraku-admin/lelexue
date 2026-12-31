import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/transform_question.dart';
import 'package:lelexue_english/ui/transform_page.dart';
import 'package:material_ui/material_ui.dart';

List<TransformQuestion> _bank() => parseTransformBank(
  File('assets/data/pep/question_bank/unit1_transform.json').readAsStringSync(),
);

void main() {
  test('题库可解析，结构完整', () {
    final qs = _bank();
    expect(qs, isNotEmpty);
    expect(qs.any((q) => !q.isSequence), isTrue);
    for (final q in qs) {
      if (q.isSequence) {
        expect(q.order!.length, q.tokens!.length);
      } else {
        expect(q.accepted, isNotEmpty);
      }
    }
  });

  test('结构不合格的题目被跳过', () {
    const bad =
        '{"questions":[{"id":"x","itemType":"transform","level":2,'
        '"stem":{"text":"s"},"answer":{"kind":"sequence","order":["a"]},'
        '"options":[{"id":"b","text":"b"}]}]}';
    expect(parseTransformBank(bad), isEmpty);
  });

  testWidgets('文本型与排序型：答对、答错、完成得分', (tester) async {
    final all = _bank();
    final text = all.firstWhere((q) => !q.isSequence);
    // PEP 题库暂无排序型，页面行为用内联排序题覆盖。
    final seq = parseTransformBank(
      '{"questions":[{"id":"seq1","itemType":"transform","level":2,'
      '"stem":{"text":"排序"},"answer":{"kind":"sequence","order":["a","b"]},'
      '"options":[{"id":"a","text":"I"},{"id":"b","text":"am"}]}]}',
    ).single;
    int? finished;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TransformPage(
            questions: [text, seq],
            onFinished: (s, t) => finished = s,
          ),
        ),
      ),
    );
    await tester.enterText(
      find.byKey(const Key('tf-input')),
      text.accepted!.first,
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('tf-submit')));
    await tester.pump();
    expect(find.text('答对了！'), findsOneWidget);
    await tester.tap(find.byKey(const Key('tfp-next')));
    await tester.pump();
    expect(find.text('第 2 / 2 题'), findsOneWidget);

    for (final id in seq.order!.reversed) {
      await tester.tap(find.byKey(Key('tf-token-$id')));
      await tester.pump();
    }
    await tester.tap(find.byKey(const Key('tf-submit')));
    await tester.pump();
    expect(find.textContaining('再想想'), findsOneWidget);
    await tester.tap(find.byKey(const Key('tfp-next')));
    await tester.pump();
    expect(find.byKey(const Key('tfp-done')), findsOneWidget);
    // 统一结算页（EN-T-400）：下一步、回到课
    expect(find.textContaining('一组'), findsOneWidget);
    expect(find.text('回到课'), findsOneWidget);
    expect(finished, 1);
  });
}
