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
    await tester.pump(const Duration(seconds: 4));

    final result = find.byKey(const ValueKey('listen-place-result'));
    var guard = 0;
    while (result.evaluate().isEmpty && guard++ < 40) {
      await tester.tap(find.byKey(const ValueKey('listen-place-listen')));
      await tester.pump(const Duration(seconds: 4));
      final engine = tester.widget<EnBuildView>(view).engine;
      final cfg = engine.config;
      // 单指令摆 1 张、双指令摆 2 张：用判分函数找出对的位置组合，一次摆对。
      final ids = [for (final p in cfg.parts) p.id];
      final slots = [for (final x in cfg.slots) x.id];
      List<String>? found;
      for (var a = 0; a < slots.length && found == null; a++) {
        if (cfg.judge?.call({slots[a]: ids[0]}).correct ?? false) {
          found = [slots[a]];
        }
      }
      for (var a = 0; a < slots.length && found == null; a++) {
        for (var b = a + 1; b < slots.length && found == null; b++) {
          if (cfg.judge?.call({slots[a]: ids[0], slots[b]: ids[1]}).correct ??
              false) {
            found = [slots[a], slots[b]];
          }
        }
      }
      for (var k = 0; k < found!.length; k++) {
        engine.place(found[k], ids[k]);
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
    expect(find.textContaining('一组'), findsOneWidget);
    expect(find.text('回到课'), findsOneWidget);
    expect(find.text('这一局学到了什么'), findsOneWidget);
  });
}
