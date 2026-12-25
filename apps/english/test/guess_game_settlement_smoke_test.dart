import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/ui/guess_game_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart' show LxButton, Mascot;

/// EN-T-400：20 个问题走到统一结算页，能看到乐乐、星级、下一步（再来一局）。
void main() {
  SpeechPlayer.enabled = false;
  testWidgets('20 个问题：390 宽能玩到统一结算页', (tester) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 900);
    await tester.pumpWidget(
      const MaterialApp(
        home: GuessGamePage(assetPath: 'assets/data/pep/unit1.json'),
      ),
    );
    final result = find.byKey(const ValueKey('guess-game-result'));
    for (var i = 0; i < 40 && find.text('选一个问题问：').evaluate().isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
    var guard = 0;
    while (result.evaluate().isEmpty && guard++ < 60) {
      final confirm = find.text('确定提问');
      if (confirm.evaluate().isNotEmpty) {
        await tester.ensureVisible(confirm);
        await tester.tap(confirm);
        await tester.pump();
        continue;
      }
      final buttons = tester
          .widgetList<LxButton>(find.byType(LxButton))
          .toList();
      final guessing = find.text('或者直接猜：').evaluate().isNotEmpty;
      // 直接猜阶段：猜按钮排在提问按钮之后；逐个猜到猜中为止。
      final target = guessing ? buttons.last : buttons.first;
      final f = find.widgetWithText(LxButton, target.label).first;
      await tester.ensureVisible(f);
      await tester.tap(f);
      await tester.pump();
    }
    expect(tester.takeException(), isNull);
    expect(result, findsOneWidget, reason: '没有到结算页');
    expect(find.byType(Mascot), findsOneWidget, reason: '没有乐乐');
    expect(find.byIcon(Icons.star_rounded), findsWidgets);
    expect(find.text('再来一局'), findsOneWidget);
    expect(find.text('回到课'), findsOneWidget);
    expect(find.text('这一局学到了什么'), findsOneWidget);
  });
}
