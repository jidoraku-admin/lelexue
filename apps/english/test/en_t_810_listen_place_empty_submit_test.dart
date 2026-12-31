import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/ui/en_drag_build_view.dart';
import 'package:lelexue_english/ui/listen_place_page.dart';
import 'package:material_ui/material_ui.dart';

/// 听音摆放（v25 第三轮）：一张牌都没放就点检查，提示「先把牌放进格子」而不是「位置不对」；
/// 摆错提示出现后，一动牌旧提示就清掉。
void main() {
  SpeechPlayer.enabled = false;
  testWidgets('没放牌点检查提示先放牌；摆放变化后清掉旧提示', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(
        home: ListenPlacePage(assetPath: 'assets/data/pep/unit1.json'),
      ),
    );
    final view = find.byType(EnBuildView);
    for (var i = 0; i < 40 && view.evaluate().isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.tap(find.byKey(const ValueKey('listen-place-listen')));
    await tester.pump(const Duration(seconds: 4));
    await tester.ensureVisible(find.text('检查'));
    await tester.tap(find.text('检查'));
    await tester.pump();
    expect(find.text('先把牌放进格子，再点检查。'), findsOneWidget);
    expect(find.textContaining('位置不对'), findsNothing);

    // 摆放有变化（这里用「清空」）：旧提示清掉。
    await tester.tap(find.text('清空'));
    await tester.pump();
    expect(find.text('先把牌放进格子，再点检查。'), findsNothing);
  });
}
