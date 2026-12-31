import 'package:flutter/services.dart' show CachingAssetBundle, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/ui/match_game_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart' show Mascot;

/// EN-T-325：翻卡挑战冒烟——390、1280 宽能打开、不空白，
/// 逐张试配对能玩到结算页（出现「再来一局」与结算文案）。
const _unit = 'assets/data/pep/unit1.json';

Finder get _cards =>
    find.descendant(of: find.byType(GridView), matching: find.byType(InkWell));

bool _live(WidgetTester tester, int i) =>
    tester.widget<InkWell>(_cards.at(i)).onTap != null;

void main() {
  SpeechPlayer.enabled = false;
  setUp(() => (rootBundle as CachingAssetBundle).clear());
  for (final width in [390.0, 1280.0]) {
    testWidgets('翻卡挑战：${width.toInt()} 宽能打开、玩到结算页', (tester) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        const MaterialApp(home: MatchGamePage(assetPath: _unit)),
      );
      for (var i = 0; i < 25 && _cards.evaluate().isEmpty; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 200)),
        );
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(tester.takeException(), isNull);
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
      // 统一结算页（EN-T-400）：乐乐、星级、下一步。
      expect(find.byKey(const ValueKey('match-game-result')), findsOneWidget);
      expect(find.byType(Mascot), findsOneWidget, reason: '没有乐乐');
      expect(find.byIcon(Icons.star_rounded), findsWidgets);
      expect(find.text('回到课'), findsOneWidget);
    });
  }
}
