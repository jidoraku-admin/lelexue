import 'package:flutter/services.dart' show CachingAssetBundle, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/ui/triple_clear_page.dart';
import 'package:material_ui/material_ui.dart';

/// EN-T-394 ①：三合一消除冒烟——390、1280 宽能打开、不空白，取牌进托盘、点托盘放回。
const _unit = 'assets/data/pep/unit1.json';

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
    testWidgets('三合一消除：$width 宽能打开、取牌与放回', (tester) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        const MaterialApp(home: TripleClearPage(assetPath: _unit)),
      );
      await _settle(tester);
      expect(tester.takeException(), isNull);
      expect(_keyed('triple-clear-card-'), findsNWidgets(3));
      await tester.tap(_keyed('triple-clear-card-').first);
      await tester.pump();
      expect(find.text('托盘 1/6'), findsOneWidget);
      await tester.tap(_keyed('triple-clear-tray-').first);
      await tester.pump();
      expect(find.text('托盘 0/6'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
