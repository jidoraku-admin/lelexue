// PH-IN-154：第四章直线传播观察、平面镜成像观察、转镜子引光打到结算页并上报一次。
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/ch04_mirror_aim_logic.dart';
import 'package:lelexue_physics/ch04_mirror_aim_page.dart';
import 'package:lelexue_physics/ch04_mirror_image_observation.dart';
import 'package:lelexue_physics/ch04_mirror_image_observation_page.dart';
import 'package:lelexue_physics/ch04_straight_light_observation.dart';
import 'package:lelexue_physics/ch04_straight_light_observation_page.dart';
import 'package:lelexue_physics/core/settle_scope.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import 'support/settlement_expect.dart';

Future<List<int>> _mount(WidgetTester tester, Widget child) async {
  tester.view.physicalSize = const Size(900, 2000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final calls = <int>[];
  await tester.pumpWidget(
    MaterialApp(
      home: PhysicsSettleScope(
        onSettled: (r) => calls.add(r.length),
        child: child,
      ),
    ),
  );
  await tester.pump();
  return calls;
}

void _expectOnce(List<int> calls) {
  expectSettlementShown();
  expect(calls, hasLength(1), reason: '到结算页后应上报恰好一次');
  expect(calls.single, greaterThan(0));
}

void main() {
  testWidgets('第四章直线传播观察：对照后上报', (tester) async {
    final raw = File(
      'assets/pep/g8a/data/ch04-straight-light-observation.json',
    ).readAsStringSync();
    final ui =
        (jsonDecode(raw) as Map<String, dynamic>)['ui']
            as Map<String, dynamic>;
    final s = parseLightScenarios(raw);
    final calls = await _mount(
      tester,
      Ch04StraightLightObservationPage(scenario: s[0], ui: ui),
    );
    await tester.tap(find.byKey(const Key('light-predict-appears')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('light-level-0')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('light-level-1')));
    await tester.pump();
    expect(calls, isEmpty);
    await tester.tap(find.byKey(const Key('light-compare')));
    await tester.pump();
    _expectOnce(calls);
  });

  testWidgets('第四章平面镜成像观察：对照后上报', (tester) async {
    final data = parseMirrorData(
      File(
        'assets/pep/g8a/data/ch04-observation-mirror-image.json',
      ).readAsStringSync(),
    );
    final calls = await _mount(
      tester,
      Ch04MirrorImageObservationPage(data: data),
    );
    await tester.tap(find.byKey(const Key('mirror-guess-10')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('mirror-set-10')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('mirror-set-20')));
    await tester.pump();
    expect(calls, isEmpty);
    await tester.tap(find.byKey(const Key('mirror-compare')));
    await tester.pump();
    _expectOnce(calls);
  });

  testWidgets('第四章转镜子引光：三关通关后结算并上报', (t) async {
    final calls = await _mount(t, const Ch04MirrorAimPage());
    for (final l in aimLevels) {
      final sol = solve(l)!;
      for (var i = 0; i < l.mirrors.length; i++) {
        for (var k = 0; k < 12; k++) {
          final f = find.byKey(Key('aim-mirror-$i'), skipOffstage: false);
          final b = t.widget<LxButton>(f);
          if (b.label == '转镜子${i + 1}（现在 ${sol[i]}°）') break;
          b.onPressed!();
          await t.pump();
        }
      }
      t
          .widget<LxButton>(
            find.byKey(const Key('aim-fire'), skipOffstage: false),
          )
          .onPressed!();
      await t.pump();
      expect(calls, isEmpty, reason: '没到结算页不应上报');
      t
          .widget<LxButton>(
            find.byKey(const Key('aim-next'), skipOffstage: false),
          )
          .onPressed!();
      await t.pump();
    }
    expect(find.byKey(const Key('aim-summary')), findsOneWidget);
    _expectOnce(calls);
  });
}
