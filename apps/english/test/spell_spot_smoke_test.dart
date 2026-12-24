import 'package:flutter/services.dart' show CachingAssetBundle, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/spell_spot_adapter.dart';
import 'package:lelexue_english/ui/spell_spot_page.dart';
import 'package:material_ui/material_ui.dart';

/// EN-T-394 ④：找拼写错冒烟——390、1280 宽能打开、不空白，点字母不报错。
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

  test('适配器：每题恰一个字母不同，词不足返回 null', () {
    final items = spellSpotItemsFromJson({
      'words': [
        for (final w in ['apple', 'banana', 'grape', 'orange', 'sun', 'a'])
          {'en': w},
      ],
    });
    expect(items, isNotNull);
    expect(items!.length, 5);
    for (final i in items) {
      expect(i.shown, isNot(i.word));
      expect(i.wrongIndex, greaterThan(0));
    }
    expect(
      spellSpotItemsFromJson({
        'words': [
          {'en': 'cat'},
        ],
      }),
      isNull,
    );
  });

  for (final width in [390.0, 1280.0]) {
    testWidgets('找拼写错：$width 宽能打开、可点字母', (tester) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        const MaterialApp(home: SpellSpotPage(assetPath: _unit)),
      );
      await _settle(tester);
      expect(tester.takeException(), isNull);
      expect(find.byKey(const ValueKey('spell-spot-letter-0')), findsOneWidget);
      // 错字母永不在首位，点首位必为点错。
      await tester.tap(find.byKey(const ValueKey('spell-spot-letter-0')));
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.byKey(const ValueKey('spell-spot-notice')), findsOneWidget);
    });
  }
}
