import 'package:flutter/services.dart' show CachingAssetBundle, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/ui/triple_clear_page.dart';
import 'package:material_ui/material_ui.dart';

/// EN-T-477：三合一消除——牌是方形圆角，不是细长椭圆；图和字不被裁。
void main() {
  setUp(() => (rootBundle as CachingAssetBundle).clear());

  testWidgets('三合一消除：牌堆顶牌是方形', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(
        home: TripleClearPage(assetPath: 'assets/data/pep/unit2.json'),
      ),
    );
    final cards = find.byWidgetPredicate(
      (w) =>
          w.key is ValueKey<String> &&
          (w.key! as ValueKey<String>).value.startsWith('triple-clear-card-'),
    );
    for (var i = 0; i < 40 && cards.evaluate().isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(cards.evaluate(), isNotEmpty);
    for (final e in cards.evaluate()) {
      final size = tester.getSize(find.byWidget(e.widget));
      expect(size.width, size.height, reason: '牌不是正方形：$size');
      expect(size.width, lessThanOrEqualTo(72));
    }
    final b = tester.widget<OutlinedButton>(cards.first);
    final shape = b.style!.shape!.resolve({}) as RoundedRectangleBorder;
    expect(shape.borderRadius, isNot(BorderRadius.zero));
  });
}
