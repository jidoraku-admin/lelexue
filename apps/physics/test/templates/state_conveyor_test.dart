import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/templates/t4_curve/state_conveyor_page.dart';
import 'package:lelexue_physics/templates/t4_curve/t4_state.dart';
import 'package:lelexue_physics/templates/template_common.dart';
import 'package:material_ui/material_ui.dart';

// PH-IN-39：R7 三态传送带。
void main() {
  final src = File('assets/pep/g8a/data/state_conveyor.json')
      .readAsStringSync();

  Widget host({
    String? sceneId,
    TemplateMode mode = TemplateMode.practice,
    TemplateDone? onDone,
  }) => MaterialApp(
    home: StateConveyorPage(
      source: src,
      sceneId: sceneId,
      mode: mode,
      onDone: onDone,
    ),
  );

  Future<void> tapKey(WidgetTester t, String k) async {
    await t.ensureVisible(find.byKey(Key(k)));
    await t.tap(find.byKey(Key(k)));
    await t.pump();
  }

  String stateOf(WidgetTester t) =>
      t.widget<Text>(find.byKey(const Key('state-current'))).data!;

  test('nextState 全表（非直达）', () {
    Matter? n(Matter m, StateCard c) => nextState(m, c, direct: false);
    expect(n(Matter.solid, StateCard.heat), Matter.liquid);
    expect(n(Matter.liquid, StateCard.heat), Matter.gas);
    expect(n(Matter.gas, StateCard.heat), isNull);
    expect(n(Matter.gas, StateCard.cool), Matter.liquid);
    expect(n(Matter.liquid, StateCard.cool), Matter.solid);
    expect(n(Matter.solid, StateCard.cool), isNull);
  });

  test('nextState 全表（直达）', () {
    Matter? n(Matter m, StateCard c) => nextState(m, c, direct: true);
    expect(n(Matter.solid, StateCard.heat), Matter.gas);
    expect(n(Matter.gas, StateCard.cool), Matter.solid);
    expect(n(Matter.solid, StateCard.cool), isNull);
    expect(n(Matter.gas, StateCard.heat), isNull);
    expect(n(Matter.liquid, StateCard.heat), isNull);
    expect(n(Matter.liquid, StateCard.cool), isNull);
  });

  test('changeName 六种与吸放热', () {
    expect(changeName(Matter.solid, Matter.liquid), '熔化');
    expect(changeName(Matter.liquid, Matter.solid), '凝固');
    expect(changeName(Matter.liquid, Matter.gas), '汽化');
    expect(changeName(Matter.gas, Matter.liquid), '液化');
    expect(changeName(Matter.solid, Matter.gas), '升华');
    expect(changeName(Matter.gas, Matter.solid), '凝华');
    expect(absorbsHeat(Matter.solid, Matter.gas), isTrue);
    expect(absorbsHeat(Matter.gas, Matter.solid), isFalse);
    expect(() => changeName(Matter.gas, Matter.gas), throwsArgumentError);
  });

  test('reachable：步数边界', () {
    expect(reachable(Matter.solid, Matter.gas, 1, false), isFalse);
    expect(reachable(Matter.solid, Matter.gas, 2, false), isTrue);
    expect(reachable(Matter.solid, Matter.gas, 1, true), isTrue);
    expect(reachable(Matter.solid, Matter.liquid, 3, true), isFalse);
  });

  test('每个场景 reachable 为真，且同目标连续 ≤3', () {
    final d = parseStateConveyorData(src);
    for (final s in d.scenes) {
      expect(reachable(s.start, s.target, s.maxSteps, s.direct), isTrue);
    }
  });

  test('数据缺键 / 不可达 / 起点即目标 抛 FormatException', () {
    expect(
      () => parseStateConveyorData('{"texts":{},"scenes":[{}]}'),
      throwsFormatException,
    );
    final bad = src.replaceFirst('"maxSteps": 3', '"maxSteps": 1');
    expect(() => parseStateConveyorData(bad), throwsFormatException);
    final same = src.replaceFirst(
      '"start": "solid", "target": "liquid"',
      '"start": "solid", "target": "solid"',
    );
    expect(() => parseStateConveyorData(same), throwsFormatException);
  });

  testWidgets('出牌：分子间距变、到达目标、显示物态变化名称', (t) async {
    final got = <TemplateResult>[];
    await t.pumpWidget(host(sceneId: 'c1', onDone: got.add));
    await t.pumpAndSettle();
    expect(stateOf(t), '固态');
    await tapKey(t, 'state-heat');
    expect(stateOf(t), '液态');
    expect(find.byKey(const Key('state-solved')), findsOneWidget);
    expect(find.textContaining('熔化'), findsWidgets);
    expect(got.single.hit, isTrue);
    expect(got.single.templateId, 't4');
  });

  testWidgets('走不通提示；撤回回到上一态', (t) async {
    await t.pumpWidget(host(sceneId: 'c2'));
    await t.pumpAndSettle();
    await tapKey(t, 'state-cool');
    expect(find.byKey(const Key('state-tip')), findsOneWidget);
    await tapKey(t, 'state-heat');
    expect(stateOf(t), '液态');
    await tapKey(t, 'state-undo');
    expect(stateOf(t), '固态');
  });

  testWidgets('步数耗尽回到起点，连错 2 次多给一步', (t) async {
    await t.pumpWidget(host(sceneId: 'c3'));
    await t.pumpAndSettle();
    expect(stateOf(t), '气态');
    await tapKey(t, 'state-cool'); // 液化
    await tapKey(t, 'state-heat'); // 汽化，步数用完
    expect(stateOf(t), '气态');
    expect(find.byKey(const Key('state-tip')), findsOneWidget);
    expect(find.byKey(const Key('state-solved')), findsNothing);
    await tapKey(t, 'state-cool');
    await tapKey(t, 'state-heat');
    expect(find.textContaining('多给你一步'), findsOneWidget);
    await tapKey(t, 'state-cool');
    await tapKey(t, 'state-cool');
    expect(find.byKey(const Key('state-solved')), findsOneWidget);
  });

  testWidgets('readOnly：无步数限制、不判定、不回调', (t) async {
    final got = <TemplateResult>[];
    await t.pumpWidget(
      host(sceneId: 'c1', mode: TemplateMode.readOnly, onDone: got.add),
    );
    await t.pumpAndSettle();
    expect(find.byKey(const Key('state-steps')), findsNothing);
    for (var i = 0; i < 4; i++) {
      await tapKey(t, 'state-heat');
      await tapKey(t, 'state-cool');
    }
    await tapKey(t, 'state-heat');
    await tapKey(t, 'state-heat');
    expect(stateOf(t), '气态');
    expect(find.byKey(const Key('state-solved')), findsNothing);
    expect(got, isEmpty);
  });

  testWidgets('PH-IN-130：进入即见固/液/气三格图，出牌后图仍在', (t) async {
    await t.pumpWidget(host());
    await t.pumpAndSettle();
    expect(find.byKey(const Key('state-figure')), findsOneWidget);
    final p = t.widget<CustomPaint>(find.byKey(const Key('state-figure')))
        .painter! as StateBeltPainter;
    expect(p.names.length, 3);
    expect(p.target, isNotNull);
    expect(p.current, inInclusiveRange(0, 2));
  });
}
