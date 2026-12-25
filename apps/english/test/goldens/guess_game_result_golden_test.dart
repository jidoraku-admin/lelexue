import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/ui/guess_game_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

/// EN-T-400：20 个问题结算页 golden（决定 0094 补充）——玩到结算后截图，图里有乐乐、星级、再来一局。
/// EN-T-325 原口径：先提问缩小范围，
/// 候选词不多时直接猜，直到出现「再来一局」。
/// 每个文件只放一个用例：同文件内多个用例共用 rootBundle 缓存，资源会偶发读不到。
void main() {
  testWidgets('20 个问题：玩到结算页并截图', (tester) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.devicePixelRatio = 1;
    for (final width in [390.0]) {
      tester.view.physicalSize = Size(width, 900);
      await tester.pumpWidget(
        MaterialApp(
          key: ValueKey(width),
          home: const GuessGamePage(
            assetPath: 'assets/data/pep/unit1.json',
            fixedSecretIndex: 0,
          ),
        ),
      );
      final intro = find.textContaining('系统想好了一个本单元的英文单词');
      for (var i = 0; i < 40 && intro.evaluate().isEmpty; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 200)),
        );
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(intro, findsOneWidget, reason: '$width 整屏空白：没有玩法说明');

      final done = find.text('再来一局');
      for (var n = 0; n < 60 && done.evaluate().isEmpty; n++) {
        final buttons = find.byType(LxButton);
        if (find.text('或者直接猜：').evaluate().isNotEmpty) {
          // 「直接猜」的候选词按钮排在最后。
          final last = buttons.last;
          await tester.ensureVisible(last);
          await tester.tap(last, warnIfMissed: false);
        } else {
          if (buttons.evaluate().isEmpty) {
            // 随机答案：猜中后结算卡在列表上方，列表被滚到下面时它不在构建范围内，先滚回顶部。
            await tester.drag(find.byType(ListView), const Offset(0, 3000));
            await tester.pump(const Duration(milliseconds: 100));
            if (done.evaluate().isNotEmpty) continue;
          }
          final ask = buttons.first;
          await tester.ensureVisible(ask);
          await tester.tap(ask, warnIfMissed: false);
          await tester.pump(const Duration(milliseconds: 50));
          final ok = find.text('确定提问');
          if (ok.evaluate().isNotEmpty) {
            await tester.ensureVisible(ok);
            await tester.tap(ok, warnIfMissed: false);
          }
        }
        await tester.pump(const Duration(milliseconds: 50));
        expect(tester.takeException(), isNull, reason: '$width');
      }
      expect(done, findsOneWidget, reason: '$width 没有到结算');
      expect(find.text('这一局学到了什么'), findsOneWidget);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/guess_game_result.png'),
      );
    }
  });
}
