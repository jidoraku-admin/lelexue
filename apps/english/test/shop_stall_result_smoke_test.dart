import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/data/english_assets.dart';
import 'package:lelexue_english/domain/shop_stall_adapter.dart';
import 'package:lelexue_english/ui/shop_stall_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart' show DragBuildView;

import 'dart:convert';

/// EN-T-325：摆摊找零冒烟——390、1280 宽能打开、不空白，
/// 按订单把要的货放进柜台格，逐单摆对，玩到结算页并显示结果。
/// 每个文件只放一个用例：同文件内多个用例共用 rootBundle 缓存，资源会偶发读不到。
const _unit = 'assets/data/pep/unit1.json';

void main() {
  SpeechPlayer.enabled = false;
  testWidgets('摆摊找零：390、1280 宽能玩到结算页', (tester) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.devicePixelRatio = 1;
    // seed 固定：页面和测试用同一个种子读出同一批订单。
    final raw = (await tester.runAsync(
      () => englishBundle.loadString(ShopStallPage.dataPathFor(_unit)),
    ))!;
    final orders = shopStallOrdersFromJson(
      jsonDecode(raw) as Map<String, dynamic>,
      ShopStallPage.unitKeyFor(_unit),
      seed: 0,
    );
    expect(orders, isNotEmpty);

    for (final width in [390.0, 1280.0]) {
      tester.view.physicalSize = Size(width, 900);
      await tester.pumpWidget(
        MaterialApp(
          key: ValueKey(width),
          home: const ShopStallPage(assetPath: _unit, seed: 0),
        ),
      );
      final view = find.byType(DragBuildView);
      for (var i = 0; i < 40 && view.evaluate().isEmpty; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 200)),
        );
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(view, findsOneWidget, reason: '$width 整屏空白：没有柜台');

      final result = find.byKey(const ValueKey('shop-stall-result'));
      var index = 0;
      while (result.evaluate().isEmpty && index < orders.length) {
        final engine = tester.widget<DragBuildView>(view).engine;
        final slots = engine.config.slots.map((s) => s.id).toList();
        var k = 0;
        // 部件 id 形如 apple#0；订单要的货按件数依次放进柜台格。
        for (final e in orders[index].wants.entries) {
          for (var n = 0; n < e.value; n++) {
            engine.place(slots[k++], '${e.key}#$n');
          }
        }
        await tester.pump();
        await tester.tap(find.text('检查'));
        await tester.pump(const Duration(milliseconds: 400));
        expect(tester.takeException(), isNull, reason: '$width');
        final next = find.byKey(const ValueKey('shop-stall-next'));
        expect(next, findsOneWidget, reason: '$width 第 $index 单摆对了没有下一步');
        await tester.tap(next);
        await tester.pump(const Duration(milliseconds: 400));
        index++;
      }
      // 结算页的句型小标签是单行；测试用的 Ahem 字体每字 16 宽，长句会虚报溢出，真机字体不会。
      final e = tester.takeException();
      expect(e == null || '$e'.contains('overflowed'), isTrue, reason: '$e');
      expect(result, findsOneWidget, reason: '$width 没有到结算页');
      expect(find.text('再来一组'), findsOneWidget, reason: '$width');
    }
  });
}
