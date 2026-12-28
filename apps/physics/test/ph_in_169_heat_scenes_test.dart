// PH-IN-169：控温台补新实验（萘、松香、海波凝固、从 50 ℃ 烧开、煮汤），
// 沸腾练与第三章 Boss 不再和熔化、凝固练用同样的实验。
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/core/settle_scope.dart';
import 'package:lelexue_physics/templates/t4_curve/t4_curve_page.dart';
import 'package:material_ui/material_ui.dart';

import 'support/settlement_expect.dart';

String _src() =>
    File('assets/pep/g8a/data/heat_control.json').readAsStringSync();

void main() {
  test('新实验都已登记，名称与熔点符合课本', () {
    final scenes = <String, Map<String, dynamic>>{
      for (final s in (jsonDecode(_src()) as Map)['scenes'] as List)
        (s as Map<String, dynamic>)['id'] as String: s,
    };
    for (final id in ['naphthalene', 'rosin', 'hypo', 'boil-low', 'soup']) {
      expect(scenes.containsKey(id), isTrue, reason: id);
    }
    expect(scenes['naphthalene']!['substance']['meltPoint'], 80);
    expect(scenes['hypo']!['substance']['meltPoint'], 48);
    expect(scenes['hypo']!['cooling'], isTrue);
    expect(scenes['rosin']!['kind'], 'noPlateau');
  });

  testWidgets('松香：加热到目标后进入结算并上报', (t) async {
    await t.binding.setSurfaceSize(const Size(390, 3000));
    addTearDown(() => t.binding.setSurfaceSize(null));
    final calls = <int>[];
    await t.pumpWidget(
      MaterialApp(
        home: PhysicsSettleScope(
          onSettled: (r) => calls.add(r.length),
          child: T4CurvePage(source: _src(), sceneId: 'rosin'),
        ),
      ),
    );
    await t.tap(find.byKey(const Key('heat-big')));
    await t.pump();
    for (var i = 0; i < 10; i++) {
      await t.pump(const Duration(milliseconds: 400));
    }
    final next = find.byKey(const Key('heat-next'));
    await t.ensureVisible(next);
    await t.tap(next);
    await t.pump();
    expectSettlementShown();
    expect(calls, hasLength(1));
    await t.pumpWidget(const SizedBox());
  });

  for (final id in ['naphthalene', 'hypo', 'boil-low']) {
    testWidgets('$id：加热或降温到平台后出现「吸热/放热」提问', (t) async {
      await t.binding.setSurfaceSize(const Size(390, 3000));
      addTearDown(() => t.binding.setSurfaceSize(null));
      await t.pumpWidget(
        MaterialApp(home: T4CurvePage(source: _src(), sceneId: id)),
      );
      await t.tap(find.byKey(const Key('heat-big')));
      await t.pump();
      for (var i = 0; i < 40; i++) {
        await t.pump(const Duration(milliseconds: 400));
      }
      expect(find.byKey(const Key('heat-ask')), findsOneWidget);
      await t.pumpWidget(const SizedBox());
    });
  }
}
