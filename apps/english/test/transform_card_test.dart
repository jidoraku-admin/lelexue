import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/ui/transform_card.dart';

void main() {
  testWidgets('文本型：空输入不能提交，输入后只提交一次', (tester) async {
    final got = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TransformCard(
            source: 'I like apples.',
            hint: '改成否定句',
            onSubmitText: got.add,
          ),
        ),
      ),
    );
    expect(find.text('I like apples.'), findsOneWidget);
    expect(find.text('改成否定句'), findsOneWidget);
    expect(
      tester
          .widget<ElevatedButton>(find.byKey(const Key('tf-submit')))
          .onPressed,
      isNull,
    );
    await tester.enterText(
      find.byKey(const Key('tf-input')),
      "I don't like apples.",
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('tf-submit')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('tf-submit')), warnIfMissed: false);
    await tester.pump();
    expect(got, ["I don't like apples."]);
  });

  testWidgets('排序型：点词块成句、可撤回、排完才能提交', (tester) async {
    final got = <List<String>>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TransformCard(
            source: 'is this a cat',
            hint: '排成句子',
            tokens: const [('a', 'Is'), ('b', 'this'), ('c', 'a cat?')],
            onSubmitSequence: got.add,
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('tf-token-a')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('tf-token-c')));
    await tester.pump();
    expect(
      tester
          .widget<ElevatedButton>(find.byKey(const Key('tf-submit')))
          .onPressed,
      isNull,
    );
    await tester.tap(find.byKey(const Key('tf-undo')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('tf-token-b')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('tf-token-c')));
    await tester.pump();
    expect(
      tester.widget<Text>(find.byKey(const Key('tf-answer'))).data,
      'Is this a cat?',
    );
    await tester.tap(find.byKey(const Key('tf-submit')));
    await tester.pump();
    expect(got, [
      ['a', 'b', 'c'],
    ]);
  });
}
