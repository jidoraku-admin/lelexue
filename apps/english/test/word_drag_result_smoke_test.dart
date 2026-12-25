import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/ui/word_drag_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lelexue_english/ui/en_drag_build_view.dart';
import 'package:shared/widgets/widgets.dart' show Mascot;

/// EN-T-325：词卡拖拼冒烟——390、1280 宽能打开、不空白，
/// 按正确字母把块放进槽位，逐词拼对，玩到结算页并显示结果。
/// 每个文件只放一个用例：同文件内多个用例共用 rootBundle 缓存，资源会偶发读不到。
void main() {
  SpeechPlayer.enabled = false;
  testWidgets('词卡拖拼：390、1280 宽能玩到结算页', (tester) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.devicePixelRatio = 1;
    for (final width in [390.0, 1280.0]) {
      tester.view.physicalSize = Size(width, 900);
      await tester.pumpWidget(
        MaterialApp(
          key: ValueKey(width),
          home: const WordDragPage(assetPath: 'assets/data/pep/unit1.json'),
        ),
      );
      final view = find.byType(EnBuildView);
      for (var i = 0; i < 40 && view.evaluate().isEmpty; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 200)),
        );
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(view, findsOneWidget, reason: '$width 整屏空白：没有拖拼区');

      final result = find.byKey(const ValueKey('word-drag-result'));
      final checkYs = <double>{};
      var guard = 0;
      while (result.evaluate().isEmpty && guard++ < 30) {
        final engine = tester.widget<EnBuildView>(view).engine;
        // EN-T-406：真点击——块 id 为 p<下标>，按下标依次点，每点一块自动入下一个空槽。
        final n = engine.config.slots.length;
        for (var k = 0; k < n; k++) {
          await tester.tap(find.byKey(ValueKey('part-p$k')).first);
          await tester.pump();
        }
        checkYs.add(tester.getTopLeft(find.text('检查')).dy);
        await tester.tap(find.text('检查'));
        await tester.pump(const Duration(milliseconds: 400));
        expect(tester.takeException(), isNull, reason: '$width');
        final next = find.byKey(const ValueKey('word-drag-next'));
        expect(next, findsOneWidget, reason: '$width 拼完没有下一步按钮');
        await tester.tap(next);
        await tester.pump(const Duration(milliseconds: 400));
      }
      expect(tester.takeException(), isNull, reason: '$width');
      expect(checkYs.length, 1, reason: '$width 检查按钮位置在跳：$checkYs');
      expect(result, findsOneWidget, reason: '$width 没有到结算页');
      expect(find.text('下一步'), findsOneWidget, reason: '$width');
      expect(find.byType(Mascot), findsOneWidget, reason: '$width 没有乐乐');
      expect(find.byIcon(Icons.star_rounded), findsWidgets, reason: '$width');
      expect(find.text('回到课'), findsOneWidget, reason: '$width');
      expect(find.text('这一局学到了什么'), findsOneWidget, reason: '$width');
    }
  });
}
