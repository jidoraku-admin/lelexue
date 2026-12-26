import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/domain/word_drag_round.dart';
import 'package:lelexue_english/ui/word_shadow_view.dart';
import 'package:material_ui/material_ui.dart';

/// EN-T-463：放错弹回、不扣分；连续放错两次降档；5 字母字槽一行不折行；点选入格。
void main() {
  SpeechPlayer.enabled = false;
  testWidgets('放错弹回不扣分，两次后降档，点选拼完', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final round = WordDragRound(
      items: const [
        WordDragItem(
          id: 'apple',
          word: 'apple',
          parts: ['a', 'p', 'p', 'l', 'e'],
          zh: '苹果',
        ),
      ],
    );
    var solved = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: WordShadowView(
              round: round,
              speech: SpeechPlayer(),
              revealDuration: Duration.zero,
              autoNextDelay: const Duration(seconds: 30),
              onSolved: () => solved++,
              onAutoNext: () {},
            ),
          ),
        ),
      ),
    );
    // 5 个字母的字槽在同一行，不折行。
    final ys = {
      for (var i = 0; i < 5; i++)
        tester.getTopLeft(find.byKey(ValueKey('slot-box-$i'))).dy,
    };
    expect(ys.length, 1, reason: '5 字母字槽折行了：$ys');
    final right = tester.getTopRight(find.byKey(const ValueKey('slot-box-4')));
    expect(right.dx, lessThan(390));

    String letter(int k) =>
        (tester.widget<Draggable>(find.byKey(ValueKey('part-p$k'))).data as int)
            .toString();
    expect(letter(3), '3');

    // 把 e（p4）拖到第 1 格：不是这个字母，弹回，槽仍空，托盘里还在。
    Future<void> drag(int k, int slot) async {
      final g = await tester.startGesture(
        tester.getCenter(find.byKey(ValueKey('part-p$k'))),
      );
      await g.moveTo(tester.getCenter(find.byKey(ValueKey('slot-box-$slot'))));
      await tester.pump();
      await g.up();
      await tester.pump();
    }

    await drag(4, 0);
    expect(find.byKey(const ValueKey('slot-s0')), findsNothing);
    expect(find.byKey(const ValueKey('part-p4')), findsOneWidget);
    expect(round.wrongInWord, 1);
    expect(find.textContaining('再试试'), findsOneWidget);
    // 再放错一次：降档，第一块自动摆好。
    await drag(3, 0);
    await tester.pump(const Duration(milliseconds: 600));
    expect(round.simplified, isTrue);
    expect(find.byKey(const ValueKey('slot-s0')), findsOneWidget);
    expect(find.byKey(const ValueKey('part-p0')), findsNothing);
    // 拖对：第 2 个 p 放第 2 格。
    await drag(1, 1);
    expect(find.byKey(const ValueKey('slot-s1')), findsOneWidget);
    // 其余点选入格，拼完。
    for (final k in [2, 3, 4]) {
      await tester.tap(find.byKey(ValueKey('part-p$k')));
      await tester.pump();
    }
    expect(round.wordDone, isTrue);
    expect(solved, 1);
    expect(round.firstTryCorrect, 0);
    expect(round.totalWrong, 2);
    // 拼完后托盘清空，不再能拖。
    expect(find.byKey(const ValueKey('part-p2')), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });
}
