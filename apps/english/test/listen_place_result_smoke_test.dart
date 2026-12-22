import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/english_assets.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/domain/listen_place_adapter.dart';
import 'package:lelexue_english/ui/listen_place_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart' show DragBuildView;

/// EN-T-325：听音摆放冒烟——390、1280 宽能打开、不空白，
/// 把目标物品摆到目标位置，逐题摆对，玩到结算页并显示结果。
/// 每个文件只放一个用例：同文件内多个用例共用 rootBundle 缓存，资源会偶发读不到。
const _unit = 'assets/data/pep/unit1.json';

void main() {
  SpeechPlayer.enabled = false;
  testWidgets('听音摆放：390、1280 宽能玩到结算页', (tester) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.devicePixelRatio = 1;
    // seed 固定：页面和测试用同一个种子读出同一批题。
    final raw = (await tester.runAsync(
      () => englishBundle.loadString(ListenPlacePage.dataPathFor(_unit)),
    ))!;
    final items = listenPlaceItemsFromJson(
      jsonDecode(raw) as Map<String, dynamic>,
      ListenPlacePage.unitKeyFor(_unit),
      seed: 0,
    );
    expect(items, isNotEmpty);

    for (final width in [390.0, 1280.0]) {
      tester.view.physicalSize = Size(width, 900);
      await tester.pumpWidget(
        MaterialApp(
          key: ValueKey(width),
          home: const ListenPlacePage(assetPath: _unit, seed: 0),
        ),
      );
      final view = find.byType(DragBuildView);
      for (var i = 0; i < 40 && view.evaluate().isEmpty; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 200)),
        );
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(view, findsOneWidget, reason: '$width 整屏空白：没有场景');

      final result = find.byKey(const ValueKey('listen-place-result'));
      var index = 0;
      while (result.evaluate().isEmpty && index < items.length) {
        final engine = tester.widget<DragBuildView>(view).engine;
        engine.place(items[index].slot, items[index].item);
        await tester.pump();
        await tester.tap(find.text('检查'));
        await tester.pump(const Duration(milliseconds: 400));
        expect(tester.takeException(), isNull, reason: '$width');
        final next = find.byKey(const ValueKey('listen-place-next'));
        expect(next, findsOneWidget, reason: '$width 第 $index 题摆对了没有下一步');
        await tester.tap(next);
        await tester.pump(const Duration(milliseconds: 400));
        index++;
      }
      expect(tester.takeException(), isNull, reason: '$width');
      expect(result, findsOneWidget, reason: '$width 没有到结算页');
      expect(find.text('再来一组'), findsOneWidget, reason: '$width');
    }
  });
}
