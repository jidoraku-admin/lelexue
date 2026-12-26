import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/ui/en_drag_build_view.dart';
import 'package:lelexue_english/ui/listen_place_page.dart';
import 'package:material_ui/material_ui.dart';

/// EN-T-479：听音摆放——每个位置格有中文名，先点喇叭听指令才能摆；示意图答错后才出现；点物品选中、再点位置才放。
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
    final slotImages = find.descendant(
      of: find.byType(DragTarget<String>),
      matching: find.byType(SvgPicture),
    );
    // 没听之前：不能摆，格子里也没有示意图（不能靠看图配对）。
    expect(find.byKey(const ValueKey('listen-place-listen-first')), findsOneWidget);
    expect(slotImages, findsNothing);
    final partId = b.engine.config.id;
    await tester.tap(find.byKey(ValueKey('part-$partId')), warnIfMissed: false);
    await tester.pump();
    expect(b.engine.selectedPart, isNull, reason: '没听就不让选物品');
    // 点喇叭听一遍后才允许摆。
    await tester.tap(find.byKey(const ValueKey('listen-place-listen')));
    await tester.pump(const Duration(seconds: 2));
    expect(find.byKey(const ValueKey('listen-place-listen-first')), findsNothing);
    expect(slotImages, findsNothing, reason: '答错之前仍不给图');
    // 点物品只是选中：槽还是空的；再点槽才放进去。
    await tester.tap(find.byKey(ValueKey('part-$partId')));
    await tester.pump();
    expect(b.engine.placements, isEmpty);
    expect(b.engine.selectedPart, partId);
    await tester.tap(find.byKey(ValueKey('slot-${slots.first.id}')));
    await tester.pump();
    expect(b.engine.placements[slots.first.id], partId);
    // 摆错再检查，答错后才出示意图。
    final wrong = slots.firstWhere((x) => x.id != b.engine.config.id).id;
    b.engine.clear();
    b.engine.place(wrong, partId);
    await tester.pump();
    await tester.ensureVisible(find.text('检查'));
    await tester.tap(find.text('检查'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(slotImages, findsAtLeastNWidgets(slots.length - 1));
  });
}
