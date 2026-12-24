import 'package:flutter/services.dart' show CachingAssetBundle, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/ui/sort_box_page.dart';
import 'package:material_ui/material_ui.dart';

/// EN-T-394 ②：听词收进盒子冒烟——390、1280 宽能打开、不空白，点最上面的物品不报错。
const _unit = 'assets/data/pep/unit4.json';

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 25; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 200)),
    );
    await tester.pump(const Duration(milliseconds: 100));
    if (find.byType(Text).evaluate().length > 1) break;
  }
}

Finder _keyed(String prefix) => find.byWidgetPredicate((w) {
  final k = w.key;
  return k is ValueKey<String> && k.value.startsWith(prefix);
});

void main() {
  setUp(() => (rootBundle as CachingAssetBundle).clear());
  for (final width in [390.0, 1280.0]) {
    testWidgets('听词收进盒子：$width 宽能打开、可点物品', (tester) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        const MaterialApp(home: SortBoxPage(assetPath: _unit)),
      );
      await _settle(tester);
      expect(tester.takeException(), isNull);
      expect(_keyed('sort-box-item-'), findsNWidgets(3));
      expect(_keyed('sort-box-box-'), findsNWidgets(2));
      await tester.tap(_keyed('sort-box-item-').first);
      await tester.pump();
      expect(tester.takeException(), isNull);
    });
  }
}
