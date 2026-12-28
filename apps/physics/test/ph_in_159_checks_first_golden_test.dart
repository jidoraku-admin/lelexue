// PH-IN-159（决定 0094）：做完玩法后先只出考验题，答完才出结算与星级——两张 golden。
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/templates/t1_param/speed_track_page.dart';
import 'package:lelexue_physics/templates/template_checks.dart';

void main() {
  testWidgets('赛道测速场：先考验、后结算 golden', (t) async {
    final src = File('assets/pep/g8a/data/speed_track.json').readAsStringSync();
    final bank = File('assets/pep/g8a/data/ch01_application.json')
        .readAsStringSync();
    final mapping = File('assets/pep/g8a/data/check_mapping.json')
        .readAsStringSync();
    t.view.physicalSize = const Size(500, 1100);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    var passed = 0;
    await t.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        home: SpeedTrackPage(
          source: src,
          sceneId: 'track-b1',
          check: const CheckSpec(
            bankId: 'ch01_application',
            count: 2,
            knowledgeIds: ['ch01-l2', 'ch01-l3'],
          ),
          checkSource: bank,
          checkMappingSource: mapping,
          onCheckPassed: () => passed++,
        ),
      ),
    );
    await t.drag(find.byKey(const Key('st-track')), const Offset(200, 0));
    await t.pump();
    await t.enterText(find.byKey(const Key('st-input')), '2');
    await t.tap(find.byKey(const Key('st-submit')));
    await t.pump();
    await t.tap(find.byKey(const Key('st-next')));
    await t.pumpAndSettle();
    // 此时只有考验题，没有结算与星级。
    expect(find.byKey(const Key('checks-option-0')), findsOneWidget);
    expect(find.byKey(const Key('st-settlement')), findsNothing);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/ph_in_159_checks_first.png'),
    );
    var guard = 0;
    while (passed == 0 && guard++ < 8) {
      await t.tap(find.byKey(const Key('checks-option-0')));
      await t.pump();
      await t.tap(find.byKey(const Key('checks-next')));
      await t.pumpAndSettle();
    }
    expect(find.byKey(const Key('st-settlement')), findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/ph_in_159_then_settlement.png'),
    );
  });
}
