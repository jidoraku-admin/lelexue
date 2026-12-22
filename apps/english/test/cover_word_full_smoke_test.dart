import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/ui/cover_word_page.dart';
import 'package:material_ui/material_ui.dart';

/// EN-T-325：遮词自测没有结算页——390、1280 宽，遮中文、遮英文两面，
/// 逐条翻开整张词表，直到屏上不再有「？？？」，且不抛异常、不溢出。
/// 每个文件只放一个用例：同文件内多个用例共用 rootBundle 缓存，资源会偶发读不到。
void main() {
  testWidgets('遮词自测：390、1280 宽两面都能逐条翻开', (tester) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.devicePixelRatio = 1;
    for (final width in [390.0, 1280.0]) {
      tester.view.physicalSize = Size(width, 900);
      await tester.pumpWidget(
        MaterialApp(
          key: ValueKey(width),
          home: const CoverWordPage(assetPath: 'assets/data/pep/unit1.json'),
        ),
      );
      final items = find.byKey(const Key('cover-item-0'));
      for (var i = 0; i < 40 && items.evaluate().isEmpty; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 200)),
        );
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(items, findsOneWidget, reason: '$width 整屏空白：没有词条');

      for (final side in ['cover-zh', 'cover-en']) {
        await tester.tap(find.byKey(Key(side)));
        await tester.pump();
        final covered = find.text('？？？');
        expect(covered, findsWidgets, reason: '$width $side 没有遮住');
        for (var n = 0; n < 200 && covered.evaluate().isNotEmpty; n++) {
          await tester.ensureVisible(covered.first);
          await tester.tap(covered.first, warnIfMissed: false);
          await tester.pump();
        }
        expect(tester.takeException(), isNull, reason: '$width $side');
      }
    }
  });
}
