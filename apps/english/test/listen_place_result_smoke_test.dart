import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/ui/listen_place_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lelexue_english/ui/en_drag_build_view.dart';
import 'package:shared/widgets/widgets.dart' show Mascot;

/// EN-T-400：听音摆放走到统一结算页，能看到乐乐、星级、下一步。
/// 每个文件只放一个用例：同文件内多个用例共用 rootBundle 缓存，资源会偶发读不到。
void main() {
  SpeechPlayer.enabled = false;
  testWidgets('听音摆放：走到统一结算页', (tester) async {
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
    expect(view, findsOneWidget);
    // 先点喇叭听指令才能摆（EN-T-479）。
    await tester.tap(find.byKey(const ValueKey('listen-place-listen')));
    await tester.pump(const Duration(seconds: 2));

    final result = find.byKey(const ValueKey('listen-place-result'));
    var guard = 0;
    while (result.evaluate().isEmpty && guard++ < 40) {
      await tester.tap(find.byKey(const ValueKey('listen-place-listen')));
      await tester.pump(const Duration(seconds: 2));
      final engine = tester.widget<EnBuildView>(view).engine;
      final cfg = engine.config;
      // 目标物品的 id 即题目 id；用判分函数找出对的位置，一次摆对。
      for (final s in cfg.slots) {
        if ((cfg.judge?.call({s.id: cfg.id}).correct ?? false)) {
          engine.place(s.id, cfg.id);
          break;
        }
      }
      await tester.pump();
      await tester.ensureVisible(find.text('检查'));
      await tester.tap(find.text('检查'));
      await tester.pump(const Duration(milliseconds: 400));
      final next = find.byKey(const ValueKey('listen-place-next'));
      expect(next, findsOneWidget, reason: '摆对后没有下一步按钮');
      await tester.ensureVisible(next);
      await tester.tap(next);
      await tester.pump(const Duration(milliseconds: 400));
    }
    expect(tester.takeException(), isNull);
    expect(result, findsOneWidget);
    expect(find.byType(Mascot), findsOneWidget);
    expect(find.byIcon(Icons.star_rounded), findsWidgets);
    expect(find.text('再来一组'), findsOneWidget);
    expect(find.text('回到课'), findsOneWidget);
    expect(find.text('这一局学到了什么'), findsOneWidget);
  });
}
