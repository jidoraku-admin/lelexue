import 'package:flutter/services.dart' show CachingAssetBundle, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/fish_food_adapter.dart';
import 'package:lelexue_english/ui/fish_food_page.dart';
import 'package:material_ui/material_ui.dart';

/// EN-T-394 ③：捞食材冒烟——390、1280 宽能打开、不空白，点食材不报错。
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

void main() {
  setUp(() => (rootBundle as CachingAssetBundle).clear());

  test('适配器：只取食物词，不足返回 null', () {
    final items = foodItemsFromJson({
      'words': [
        for (final w in ['apple', 'banana', 'grape', 'orange', 'sun', 'apple'])
          {'en': w},
      ],
    });
    expect(items!.map((e) => e.id), ['apple', 'banana', 'grape', 'orange']);
    expect(
      foodItemsFromJson({
        'words': [
          {'en': 'apple'},
        ],
      }),
      isNull,
    );
  });

  for (final width in [390.0, 1280.0]) {
    testWidgets('捞食材：$width 宽能打开、可点食材', (tester) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        const MaterialApp(home: FishFoodPage(assetPath: _unit)),
      );
      await _settle(tester);
      expect(tester.takeException(), isNull);
      expect(find.byKey(const ValueKey('fish-food-item-0')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('fish-food-item-0')));
      await tester.pump();
      expect(tester.takeException(), isNull);
    });
  }
}
