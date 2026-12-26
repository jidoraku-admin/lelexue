import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/ui/spell_pad.dart';
import 'package:material_ui/material_ui.dart';

import 'support/spell_test_helper.dart';

// EN-T-566：看图拼词——点字母牌拼出词；点错记一次错；拼完才算答对。
void main() {
  test('canSpell：只对 3～7 个字母的单词开放', () {
    expect(canSpell('apple'), isTrue);
    expect(canSpell('ox'), isFalse);
    expect(canSpell('notebook'), isFalse);
    expect(canSpell('ice cream'), isFalse);
    expect(canSpell("Let's"), isFalse);
  });

  testWidgets('字母牌 = 词里的字母 + 2 张干扰牌；拼对才完成', (tester) async {
    var wrong = 0, done = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SpellPad(
            word: 'apple',
            onWrong: () => wrong++,
            onDone: () => done++,
          ),
        ),
      ),
    );
    expect(find.byKey(const ValueKey('spell-tile-6')), findsOneWidget);
    expect(find.byKey(const ValueKey('spell-tile-7')), findsNothing);
    await spellTapWrong(tester);
    expect(wrong, 1);
    expect(done, 0);
    await spellWord(tester);
    expect(wrong, 1);
    expect(done, 1);
  });

  testWidgets('点错的牌不占位：错一次后还能接着拼', (tester) async {
    var wrong = 0, done = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SpellPad(
            word: 'cat',
            onWrong: () => wrong++,
            onDone: () => done++,
          ),
        ),
      ),
    );
    await spellTapWrong(tester);
    await spellTapWrong(tester);
    expect(wrong, 2);
    await spellWord(tester);
    expect(done, 1);
  });

  testWidgets('不可用时点牌没反应', (tester) async {
    var wrong = 0, done = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SpellPad(
            word: 'cat',
            enabled: false,
            onWrong: () => wrong++,
            onDone: () => done++,
          ),
        ),
      ),
    );
    await tester.tap(
      find.byKey(const ValueKey('spell-tile-0')),
      warnIfMissed: false,
    );
    expect(wrong + done, 0);
  });
}
