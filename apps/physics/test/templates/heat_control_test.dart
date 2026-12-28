import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/templates/t4_curve/t4_curve.dart';
import 'package:lelexue_physics/templates/t4_curve/t4_curve_page.dart';
import 'package:lelexue_physics/templates/template_checks.dart';
import 'package:lelexue_physics/templates/template_common.dart';
import 'package:material_ui/material_ui.dart';

// PH-IN-39：R6 火候控制。
void main() {
  final src = File('assets/pep/g8a/data/heat_control.json').readAsStringSync();
  const tick = Duration(milliseconds: 400);

  const ice = Substance(
    name: '冰',
    meltPoint: 0,
    boilPoint: 100,
    crystalline: true,
    startTemp: -10,
  );
  const wax = Substance(
    name: '蜡',
    meltPoint: 60,
    boilPoint: 300,
    crystalline: false,
    heatRate: 3,
    startTemp: 30,
  );

  Widget host({
    String? sceneId,
    TemplateMode mode = TemplateMode.practice,
    TemplateDone? onDone,
  }) => MaterialApp(
    home: T4CurvePage(
      source: src,
      sceneId: sceneId,
      mode: mode,
      onDone: onDone,
    ),
  );

  void tall(WidgetTester t) {
    t.view.physicalSize = const Size(800, 3000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
  }

  Future<void> tapKey(WidgetTester t, String k) async {
    await t.ensureVisible(find.byKey(Key(k)));
    await t.tap(find.byKey(Key(k)));
    await t.pump();
  }

  Future<void> run(WidgetTester t, int n) async {
    for (var i = 0; i < n; i++) {
      await t.pump(tick);
    }
  }

  List<CurvePoint> curveOf(WidgetTester t) =>
      (t.widget<CustomPaint>(find.byKey(const Key('heat-curve'))).painter!
              as T4CurvePainter)
          .points;

  test('晶体在熔点出现 melting 平台且温度不变', () {
    final c = simulateHeating(ice, List.filled(10, 2.0), 1);
    expect(c.length, 11);
    expect(c.first.phase, 'solid');
    final melting = c.where((p) => p.phase == 'melting').toList();
    expect(melting.length, greaterThanOrEqualTo(5));
    expect(melting.every((p) => p.temp == 0), isTrue);
    expect(plateauFound(c), isTrue);
  });

  test('非晶体无平台，温度一直升', () {
    final c = simulateHeating(wax, List.filled(12, 2.0), 1);
    expect(c.any((p) => p.phase == 'melting'), isFalse);
    for (var i = 1; i < c.length; i++) {
      expect(c[i].temp, greaterThan(c[i - 1].temp));
    }
    expect(plateauFound(c), isFalse);
  });

  test('沸点处出现 boiling 平台；功率为 0 不升温也不推进相变', () {
    const water = Substance(
      name: '水',
      meltPoint: 0,
      boilPoint: 100,
      crystalline: true,
      startTemp: 90,
    );
    final c = simulateHeating(water, List.filled(8, 2.0), 1);
    expect(
      c.where((p) => p.phase == 'boiling').every((p) => p.temp == 100),
      isTrue,
    );
    expect(trailingBoiling(c), greaterThanOrEqualTo(5));
    final off = simulateHeating(water, [2, 2, 0, 0], 1);
    expect(off[3].temp, off[2].temp);
    expect(off[4].temp, off[2].temp);
    expect(off[4].phase, isNot('boiling'));
    expect(trailingBoiling(off), 0);
    final zero = simulateHeating(ice, [0, 0, 0], 1);
    expect(zero.every((p) => p.temp == -10), isTrue);
  });

  test('小火更慢：同样步数温度更低；大火更快走完平台', () {
    final big = simulateHeating(ice, List.filled(5, 2.0), 1);
    final small = simulateHeating(ice, List.filled(5, 1.0), 1);
    expect(small.last.temp, lessThanOrEqualTo(big.last.temp));
    expect(small[3].phase, 'melting');
  });

  test('plateauFound 边界：长度不足、温度波动、不同相变不连成一段', () {
    List<CurvePoint> mk(List<(double, String)> xs) => [
      for (var i = 0; i < xs.length; i++)
        (t: i.toDouble(), temp: xs[i].$1, phase: xs[i].$2),
    ];
    expect(
      plateauFound(mk([for (var i = 0; i < 4; i++) (0, 'melting')])),
      isFalse,
    );
    expect(
      plateauFound(mk([for (var i = 0; i < 5; i++) (0, 'melting')])),
      isTrue,
    );
    expect(
      plateauFound(
        mk([
          (0, 'melting'),
          (0, 'melting'),
          (2, 'melting'),
          (2, 'melting'),
          (2, 'melting'),
        ]),
      ),
      isFalse,
    );
    expect(
      plateauFound(
        mk([
          (0, 'melting'),
          (0, 'melting'),
          (0, 'melting'),
          (100, 'boiling'),
          (100, 'boiling'),
          (100, 'boiling'),
        ]),
      ),
      isFalse,
    );
    expect(plateauFound(const []), isFalse);
  });

  test('数据解析：键齐全，缺键与坏数据报错', () {
    final d = parseHeatControlData(src);
    for (final k in heatControlTextKeys) {
      expect(d.text(k), isNotEmpty);
    }
    expect(d.scenes.length, 10);
    final noKey = jsonDecode(src) as Map<String, dynamic>;
    (noKey['texts'] as Map).remove('ask');
    expect(
      () => parseHeatControlData(jsonEncode(noKey)),
      throwsFormatException,
    );
    final bad = jsonDecode(src) as Map<String, dynamic>;
    (bad['scenes'] as List)[1]['goal'] = {'reachTemp': 10};
    expect(() => parseHeatControlData(jsonEncode(bad)), throwsFormatException);
  });

  test('同一玩法连续不超过 3 个', () {
    final m = jsonDecode(src) as Map<String, dynamic>;
    final list = m['scenes'] as List;
    for (var i = 0; i < 4; i++) {
      list.add(Map<String, dynamic>.from(list[0] as Map)..['id'] = 'x$i');
    }
    expect(() => parseHeatControlData(jsonEncode(m)), throwsFormatException);
  });

  testWidgets('点大火→曲线点增长→走平→提问；答错可再试，答对出说明', (t) async {
    tall(t);
    final got = <TemplateResult>[];
    await t.pumpWidget(host(sceneId: 'ice', onDone: got.add));
    expect(curveOf(t).length, 1);
    await tapKey(t, 'heat-big');
    await run(t, 3);
    expect(curveOf(t).length, 4);
    expect(find.byKey(const Key('heat-ask')), findsNothing);
    await run(t, 3);
    expect(find.byKey(const Key('heat-ask')), findsOneWidget);
    final n = curveOf(t).length;
    await t.pump(tick * 3);
    expect(curveOf(t).length, n, reason: '提问时实验暂停');
    await tapKey(t, 'heat-no');
    expect(find.byKey(const Key('heat-tip')), findsOneWidget);
    expect(got, isEmpty);
    await tapKey(t, 'heat-yes');
    expect(find.byKey(const Key('heat-solved')), findsOneWidget);
    expect(find.textContaining('继续吸热，但温度不变'), findsOneWidget);
    expect(got.length, 1);
    expect(got.first.templateId, 't4');
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('连错两次出现提示线文案；暂停/继续不丢点', (t) async {
    tall(t);
    await t.pumpWidget(host(sceneId: 'ice'));
    await tapKey(t, 'heat-big');
    await run(t, 6);
    await tapKey(t, 'heat-no');
    await tapKey(t, 'heat-no');
    expect(find.byKey(const Key('heat-guide-tip')), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await t.pumpWidget(host(sceneId: 'wax'));
    await tapKey(t, 'heat-big');
    await run(t, 2);
    final n = curveOf(t).length;
    await tapKey(t, 'heat-pause');
    await run(t, 3);
    expect(curveOf(t).length, n);
    await tapKey(t, 'heat-pause');
    await run(t, 2);
    expect(curveOf(t).length, n + 2);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('蜡：一路加热到目标温度，无平台，完成', (t) async {
    tall(t);
    final got = <TemplateResult>[];
    await t.pumpWidget(host(sceneId: 'wax', onDone: got.add));
    await tapKey(t, 'heat-big');
    await run(t, 10);
    expect(find.byKey(const Key('heat-ask')), findsNothing);
    expect(find.byKey(const Key('heat-solved')), findsOneWidget);
    expect(got.length, 1);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('让水一直沸腾：中途关火提示可再试；持续加热完成', (t) async {
    tall(t);
    final got = <TemplateResult>[];
    await t.pumpWidget(host(sceneId: 'keep', onDone: got.add));
    await tapKey(t, 'heat-big');
    await run(t, 4);
    await tapKey(t, 'heat-off');
    await run(t, 1);
    expect(find.textContaining('关火后沸腾就停了'), findsOneWidget);
    expect(got, isEmpty);
    await tapKey(t, 'heat-big');
    await run(t, 8);
    expect(find.byKey(const Key('heat-solved')), findsOneWidget);
    expect(got.length, 1);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('readOnly：自动播放、无提问与按钮、onDone 零调用，播完计时器停止', (t) async {
    var n = 0;
    await t.pumpWidget(
      host(sceneId: 'ice', mode: TemplateMode.readOnly, onDone: (_) => n++),
    );
    expect(find.byKey(const Key('heat-big')), findsNothing);
    expect(find.byKey(const Key('heat-target')), findsNothing);
    await run(t, 10);
    expect(curveOf(t).length, 11);
    expect(find.byKey(const Key('heat-ask')), findsNothing);
    expect(find.byKey(const Key('heat-explain')), findsOneWidget);
    await run(t, 20);
    expect(curveOf(t).length, 27);
    await t.pump(tick * 3);
    expect(curveOf(t).length, 27);
    expect(n, 0);
  });

  testWidgets('dispose 后无挂起计时器', (t) async {
    tall(t);
    await t.pumpWidget(host(sceneId: 'ice'));
    await tapKey(t, 'heat-small');
    await run(t, 2);
    await t.pumpWidget(const SizedBox());
  });

  Future<void> reachFinished(WidgetTester t, Widget w) async {
    tall(t);
    await t.pumpWidget(w);
    await tapKey(t, 'heat-big');
    await run(t, 10);
    await tapKey(t, 'heat-next');
    expect(find.byKey(const Key('heat-finished')), findsOneWidget);
  }

  testWidgets('过关考验：结算处接 TemplateChecks，答完只上报一次', (t) async {
    final bank = File('assets/pep/g8a/data/ch03-temperature-concept.json')
        .readAsStringSync();
    final mapping = File('assets/pep/g8a/data/check_mapping.json')
        .readAsStringSync();
    var passed = 0;
    await reachFinished(
      t,
      MaterialApp(
        home: T4CurvePage(
          source: src,
          sceneId: 'wax',
          check: const CheckSpec(
            bankId: 'ch03-temperature-concept',
            count: 2,
            knowledgeIds: [],
          ),
          checkSource: bank,
          checkMappingSource: mapping,
          onCheckPassed: () => passed++,
        ),
      ),
    );
    var guard = 0;
    while (find.byKey(const Key('checks-passed')).evaluate().isEmpty &&
        guard++ < 8) {
      await t.ensureVisible(find.byKey(const Key('checks-option-0')));
      await t.tap(find.byKey(const Key('checks-option-0')));
      await t.pump();
      await t.ensureVisible(find.byKey(const Key('checks-next')));
      await t.tap(find.byKey(const Key('checks-next')));
      await t.pump(const Duration(milliseconds: 300));
    }
    expect(find.byKey(const Key('checks-passed')), findsOneWidget);
    expect(passed, 1);
    // PH-IN-159：考验答完后才出结算与星级。
    expect(find.byKey(const Key('heat-settlement')), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('PH-IN-159：考验未答完时不出结算星级', (t) async {
    final bank = File('assets/pep/g8a/data/ch03-temperature-concept.json')
        .readAsStringSync();
    final mapping = File('assets/pep/g8a/data/check_mapping.json')
        .readAsStringSync();
    await reachFinished(
      t,
      MaterialApp(
        home: T4CurvePage(
          source: src,
          sceneId: 'wax',
          check: const CheckSpec(
            bankId: 'ch03-temperature-concept',
            count: 2,
            knowledgeIds: [],
          ),
          checkSource: bank,
          checkMappingSource: mapping,
        ),
      ),
    );
    await t.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const Key('checks-option-0')), findsOneWidget);
    expect(find.byKey(const Key('heat-settlement')), findsNothing);
    await t.pumpWidget(const SizedBox());
  });

  test('PH-IN-159：不同种子抽到不同考验题', () {
    final bank = [
      for (var i = 0; i < 10; i++)
        {'id': 'q$i', 'lesson': 'a', 'options': ['x', 'y'], 'answer': 0},
    ];
    const spec = CheckSpec(bankId: 'b', count: 2, knowledgeIds: []);
    final a = pickChecks(bank, spec, seed: 1).map((q) => q['id']).toList();
    final b = pickChecks(bank, spec, seed: 2).map((q) => q['id']).toList();
    expect(a, isNot(equals(b)));
  });

  testWidgets('不传 check：结算页没有过关考验', (t) async {
    await reachFinished(t, host(sceneId: 'wax'));
    expect(find.byKey(const Key('checks-prompt')), findsNothing);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('sceneIds：只玩指定的场景，按给出的顺序（熔化课：先冰再蜡）', (t) async {
    tall(t);
    await t.pumpWidget(
      MaterialApp(
        home: T4CurvePage(source: src, sceneIds: const ['wax', 'ice']),
      ),
    );
    await t.pump();
    // 第一个场景是列表里的第一个（蜡），不是数据里的第一个（冰）。
    expect(find.textContaining('蜡'), findsWidgets);
    expect(find.textContaining('冰'), findsNothing);
  });

  test('降温凝固：液态水降到 0 ℃ 出现凝固平台，之后变固态继续降温', () {
    const water = Substance(
      name: '水',
      meltPoint: 0,
      boilPoint: 100,
      crystalline: true,
      startTemp: 20,
    );
    final c = simulateCooling(water, List.filled(40, 2.0), 1);
    expect(c.first.phase, 'liquid');
    expect(c.first.temp, 20);
    expect(c.any((p) => p.phase == 'freezing'), isTrue);
    for (final p in c.where((p) => p.phase == 'freezing')) {
      expect(p.temp, closeTo(0, 1e-9));
    }
    expect(c.last.phase, 'solid');
    expect(c.last.temp, lessThan(0));
    expect(plateauFound(c), isTrue);
  });

  testWidgets('凝固场景：按钮写「冷」、走平后问「还在放热吗」', (t) async {
    tall(t);
    await t.pumpWidget(host(sceneId: 'freeze'));
    await t.pump();
    expect(find.text('大冷'), findsOneWidget);
    expect(find.text('大火'), findsNothing);
    await t.tap(find.byKey(const Key('heat-big')));
    for (var i = 0; i < 60 && find.byKey(const Key('heat-ask')).evaluate().isEmpty; i++) {
      await t.pump(const Duration(milliseconds: 800));
    }
    expect(find.textContaining('还在放热吗'), findsOneWidget);
    await t.tap(find.byKey(const Key('heat-yes')));
    await t.pump();
    expect(find.byKey(const Key('heat-solved')), findsOneWidget);
  });
}
