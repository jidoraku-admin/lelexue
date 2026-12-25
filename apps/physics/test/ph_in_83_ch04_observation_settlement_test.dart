import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/ch04_mirror_image_observation.dart';
import 'package:lelexue_physics/ch04_mirror_image_observation_page.dart';
import 'package:lelexue_physics/ch04_straight_light_observation.dart';
import 'package:lelexue_physics/ch04_straight_light_observation_page.dart';
import 'package:material_ui/material_ui.dart';
import 'support/settlement_expect.dart';

void main() {
  testWidgets('直线传播观测关：对照后能看到乐乐、星级、下一步', (tester) async {
    const path = 'assets/pep/g8a/data/ch04-straight-light-observation.json';
    final raw = File(path).readAsStringSync();
    final ui =
        (jsonDecode(raw) as Map<String, dynamic>)['ui']
            as Map<String, dynamic>;
    final s = parseLightScenarios(raw);
    await tester.binding.setSurfaceSize(const Size(500, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        home: Ch04StraightLightObservationPage(scenario: s[0], ui: ui),
      ),
    );
    await tester.tap(find.byKey(const Key('light-predict-appears')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('light-level-0')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('light-level-1')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('light-compare')));
    await tester.pump();
    expectSettlementShown();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/ph_in_83_light_settlement.png'),
    );
  });

  testWidgets('平面镜成像观测关：对照后能看到乐乐、星级、下一步', (tester) async {
    final data = parseMirrorData(
      File(
        'assets/pep/g8a/data/ch04-observation-mirror-image.json',
      ).readAsStringSync(),
    );
    await tester.binding.setSurfaceSize(const Size(500, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(home: Ch04MirrorImageObservationPage(data: data)),
    );
    await tester.tap(find.byKey(const Key('mirror-guess-10')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('mirror-set-10')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('mirror-set-20')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('mirror-compare')));
    await tester.pump();
    expectSettlementShown();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/ph_in_83_mirror_settlement.png'),
    );
  });
}
