import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/ui/en_drag_build_view.dart';
import 'package:lelexue_english/ui/listen_place_page.dart';
import 'package:material_ui/material_ui.dart';

/// EN-T-479：听音摆放——每个位置格有示意图和中文名，每个物品块有图；点物品选中、再点位置才放。
void main() {
  SpeechPlayer.enabled = false;
  testWidgets('听音摆放：格子有图和中文名，先点物品再点位置', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(
        home: ListenPlacePage(assetPath: 'assets/data/pep/unit1.json'),
      ),
    );
    final view = find.byType(EnBuildView);
    for (var i = 0; i < 40 && view.evaluate().isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.pump(const Duration(milliseconds: 500));
    final b = tester.widget<EnBuildView>(view);
    expect(b.partPicture, isNotNull);
    expect(b.slotPicture, isNotNull);
    expect(b.tapSelects, isTrue);
    final slots = b.engine.config.slots;
    expect(slots.length, greaterThanOrEqualTo(2));
    for (final s in slots) {
      expect(s.label, isNotEmpty, reason: '${s.id} 缺中文名');
      expect(find.text(s.label!), findsOneWidget);
    }
    // 每个位置格都有示意图。
    expect(
      find.descendant(
        of: find.byType(DragTarget<String>),
        matching: find.byType(SvgPicture),
      ),
      findsAtLeastNWidgets(slots.length),
    );
    // 点物品只是选中：槽还是空的；再点槽才放进去。
    final partId = b.engine.config.id;
    await tester.tap(find.byKey(ValueKey('part-$partId')));
    await tester.pump();
    expect(b.engine.placements, isEmpty);
    expect(b.engine.selectedPart, partId);
    await tester.tap(find.byKey(ValueKey('slot-${slots.first.id}')));
    await tester.pump();
    expect(b.engine.placements[slots.first.id], partId);
  });
}
