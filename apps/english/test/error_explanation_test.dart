import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/error_explanation.dart';
import 'package:lelexue_english/ui/error_explanation_card.dart';

ErrorExplanation _e() => ErrorExplanation(
  kind: ErrorKind.wordChoice,
  rule: '早上见面说 Good morning。',
  correctUsage: 'Good morning, Miss Li.',
  whyWrong: '现在是早上，不能用 Good night。',
);

void main() {
  test('三段内容缺一不可', () {
    expect(
      () => ErrorExplanation(
        kind: ErrorKind.grammar,
        rule: ' ',
        correctUsage: 'a',
        whyWrong: 'b',
      ),
      throwsArgumentError,
    );
  });

  test('按错误类型取预写讲解，没有时返回 null', () {
    final bank = ErrorExplanationBank({ErrorKind.wordChoice: _e()});
    expect(bank.lookup(ErrorKind.wordChoice)?.rule, contains('Good morning'));
    expect(bank.lookup(ErrorKind.spelling), isNull);
  });

  testWidgets('讲解卡首帧同时显示规则、正确用法、本题错因', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: ErrorExplanationCard(explanation: _e())),
      ),
    );
    expect(find.byKey(const Key('ee-rule')), findsOneWidget);
    expect(find.text('Good morning, Miss Li.'), findsOneWidget);
    expect(find.text('现在是早上，不能用 Good night。'), findsOneWidget);
  });
}
