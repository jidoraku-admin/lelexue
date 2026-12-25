import 'package:flutter/services.dart' show CachingAssetBundle, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/ui/spell_spot_page.dart';
import 'package:material_ui/material_ui.dart';

/// EN-T-479：找拼写错——手指提示不再一开始就指着答案：点错后或停顿后才出；题干图下面有中文释义。
void main() {
  setUp(() => (rootBundle as CachingAssetBundle).clear());

  testWidgets('找拼写错：开始没有手指，点错一次后出现，下一题又收起；有中文释义', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(
        home: SpellSpotPage(assetPath: 'assets/data/pep/unit1.json'),
      ),
    );
    final letter0 = find.byKey(const ValueKey('spell-spot-letter-0'));
    for (var i = 0; i < 40 && letter0.evaluate().isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(
      find.byKey(const ValueKey('finger-hint')),
      findsNothing,
      reason: '一开始不该指着答案',
    );
    final zh = tester.widget<Text>(find.byKey(const ValueKey('spell-spot-zh')));
    expect(zh.data, isNotEmpty);
    // 点错（首位永远不是错字母）→ 出手指。
    await tester.tap(letter0);
    await tester.pump();
    expect(find.byKey(const ValueKey('finger-hint')), findsOneWidget);
    expect(zh.data, isNotEmpty);
  });

  testWidgets('找拼写错：停顿一会儿没动，手指才出现', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(
        home: SpellSpotPage(assetPath: 'assets/data/pep/unit1.json'),
      ),
    );
    final letter0 = find.byKey(const ValueKey('spell-spot-letter-0'));
    for (var i = 0; i < 40 && letter0.evaluate().isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byKey(const ValueKey('finger-hint')), findsNothing);
    await tester.pump(SpellSpotPageIdle.after + const Duration(seconds: 1));
    expect(find.byKey(const ValueKey('finger-hint')), findsOneWidget);
  });
}
