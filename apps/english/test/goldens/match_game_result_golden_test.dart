import 'package:flutter/services.dart' show CachingAssetBundle, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/ui/match_game_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart' show Mascot;

/// EN-T-400：翻卡挑战结算页 golden（决定 0094 补充）——逐张配对玩到结算后截图，
/// 图里有乐乐、星级、再来一局、回到课。每个文件只放一个用例。
Finder get _cards =>
    find.descendant(of: find.byType(GridView), matching: find.byType(InkWell));

bool _live(WidgetTester tester, int i) =>
    tester.widget<InkWell>(_cards.at(i)).onTap != null;

void main() {
  SpeechPlayer.enabled = false;
  setUp(() => (rootBundle as CachingAssetBundle).clear());
  testWidgets('翻卡挑战：玩到结算页并截图', (tester) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 900);
    await tester.pumpWidget(
      const MaterialApp(
        home: MatchGamePage(assetPath: 'assets/data/pep/unit1.json'),
      ),
    );
    for (var i = 0; i < 25 && _cards.evaluate().isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(_cards, findsWidgets, reason: '整屏空白：没有牌');
    final n = _cards.evaluate().length;
    for (var a = 0; a < n; a++) {
      if (find.textContaining('一组').evaluate().isNotEmpty) break;
      if (!_live(tester, a)) continue;
      for (var b = a + 1; b < n; b++) {
        if (!_live(tester, a)) break;
        if (!_live(tester, b)) continue;
        await tester.tap(_cards.at(a));
        await tester.pump();
        await tester.tap(_cards.at(b));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 800));
        await tester.pump(const Duration(milliseconds: 400));
        if (find.textContaining('一组').evaluate().isNotEmpty) break;
      }
    }
    expect(tester.takeException(), isNull);
    expect(find.textContaining('一组'), findsOneWidget);
    expect(find.byType(Mascot), findsOneWidget);
    expect(find.byIcon(Icons.star_rounded), findsWidgets);
    expect(find.text('回到课'), findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/match_game_result.png'),
    );
  });
}
