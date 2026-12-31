import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/templates/t3_gauge/t3_gauge.dart';
import 'package:lelexue_physics/templates/t6_weigh/t6_weigh.dart';
import 'package:lelexue_physics/templates/t6_weigh/t6_weigh_page.dart';
import 'package:lelexue_physics/templates/template_checks.dart';
import 'package:lelexue_physics/templates/template_common.dart';
import 'package:material_ui/material_ui.dart';

// PH-IN-39：R12 称量与鉴宝（密度）。
void main() {
  final src = File('assets/pep/g8a/data/weigh_appraise.json')
      .readAsStringSync();
  final tableSrc = File('assets/pep/g8a/data/substance_table.json')
      .readAsStringSync();
  final table = parseSubstanceTable(jsonDecode(tableSrc));

  void tall(WidgetTester t) {
    t.view.physicalSize = const Size(800, 4000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
  }

  Widget host({
    String? sceneId,
    TemplateMode mode = TemplateMode.practice,
    TemplateDone? onDone,
  }) => MaterialApp(
    home: T6WeighPage(
      source: src,
      tableSource: tableSrc,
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

  /// 按砝码盒下标依次点入右盘，再按次数拨游码。
  Future<void> weigh(WidgetTester t, List<int> idx, int riderClicks) async {
    for (final i in idx) {
      await tapKey(t, 'w-weight-$i');
    }
    for (var i = 0; i < riderClicks; i++) {
      await tapKey(t, 'w-rider-plus');
    }
  }

  test('balanceMass：砝码加游码', () {
    expect(balanceMass([20, 5, 2], 0.4), closeTo(27.4, 1e-9));
    expect(balanceMass([], 0), 0);
  });

  test('beamTilt 符号与平衡', () {
    expect(beamTilt(27, 27), 0);
    expect(beamTilt(27, 50), greaterThan(0), reason: '右盘重，偏右');
    expect(beamTilt(27, 5), lessThan(0), reason: '左盘重，偏左');
    expect(beamTilt(27, 1000), 12, reason: '封顶');
    expect(beamTilt(1000, 27), -12);
    expect(beamTilt(10, 11, maxDeg: 20), closeTo(4, 1e-9));
  });

  test('balanced 容差边界', () {
    expect(balanced(27, 27.2), isTrue);
    expect(balanced(27, 26.8), isTrue);
    expect(balanced(27, 27.4), isFalse);
    expect(balanced(27, 26.6), isFalse);
  });

  test('cylinderRise 与 density', () {
    expect(cylinderRise(40, 50), 10);
    expect(density(27, 10), closeTo(2.7, 1e-9));
    expect(() => density(27, 0), throwsArgumentError);
    expect(() => density(27, -1), throwsArgumentError);
  });

  test('matchSubstance 命中与未命中', () {
    expect(matchSubstance(2.7, table), '铝');
    expect(matchSubstance(7.88, table), '铁');
    expect(matchSubstance(19.27, table), '金');
    expect(matchSubstance(5.0, table), isNull);
    expect(matchSubstance(7.9 + 0.15, table), '铁', reason: '容差边界');
    expect(matchSubstance(7.9 + 0.2, table), isNull);
  });

  test('densityAnswerOk 容差', () {
    expect(densityAnswerOk(7.9, 7.88), isTrue);
    expect(densityAnswerOk(7.8, 7.88), isTrue);
    expect(densityAnswerOk(0.63, 7.88), isFalse, reason: '把 V/m 算反');
  });

  test('canBalance：能称出与称不出', () {
    expect(canBalance([20, 5, 2], 5, 0.2, 27.0), isTrue);
    expect(canBalance([20, 5, 2], 5, 0.2, 100), isFalse);
    expect(canBalance([1], 0.4, 0.2, 5.0), isFalse);
  });

  test('密度表每项 > 0；缺项抛 FormatException', () {
    expect(table.values.every((v) => v > 0), isTrue);
    expect(table.length, greaterThanOrEqualTo(5));
    expect(
      () => parseSubstanceTable({
        'substances': {'x': 0},
      }),
      throwsFormatException,
    );
    expect(() => parseSubstanceTable({}), throwsFormatException);
  });

  test('场景数据：每件都可称、可读、可鉴宝，且真假都有', () {
    final d = parseWeighData(src, table);
    expect(d.scenes.length, greaterThanOrEqualTo(5));
    var fake = 0, real = 0;
    for (final s in d.scenes) {
      expect(canBalance(s.weightSet, d.riderMax, d.riderStep, s.massG), isTrue);
      expect(s.v1, lessThanOrEqualTo(s.maxMl), reason: s.id);
      final m = matchSubstance(s.rho, table);
      expect(m, isNotNull, reason: s.id);
      if (s.goal == 'appraise') {
        m == s.claimed ? real++ : fake++;
      }
    }
    expect(real, greaterThan(0));
    expect(fake, greaterThan(0));
  });

  test('数据解析：缺键、称不出、水面超量程、claimed 不在表里抛 FormatException', () {
    for (final k in weighTextKeys) {
      final bad = src.replaceFirst('"$k":', '"x_$k":');
      expect(
        () => parseWeighData(bad, table),
        throwsFormatException,
        reason: k,
      );
    }
    final heavy = src.replaceFirst('"massG": 27.0', '"massG": 270.0');
    expect(() => parseWeighData(heavy, table), throwsFormatException);
    final over = src.replaceFirst('"v0": 40', '"v0": 95');
    expect(() => parseWeighData(over, table), throwsFormatException);
    final claim = src.replaceFirst('"claimed": "铁"', '"claimed": "钛"');
    expect(() => parseWeighData(claim, table), throwsFormatException);
  });

  test('量筒读数复用 T3 gaugeCorrect（kind: cylinder）', () {
    final s = parseWeighData(src, table).scenes.first;
    expect(s.gauge.kind, 'cylinder');
    expect(gaugeCorrect(s.gauge, 40, 40), isTrue);
    expect(gaugeCorrect(s.gauge, 42, 40), isFalse);
  });

  testWidgets('称→量→算→鉴宝（真品）：全流程并上报一次', (t) async {
    tall(t);
    final done = <TemplateResult>[];
    await t.pumpWidget(host(sceneId: 'w2', onDone: done.add));
    // w2：39.4 g；砝码盒 [50,20,20,10,5,2,2,1] → 20+10+5+2+2=39，游码 0.4。
    expect(find.byKey(const Key('w-record')), findsNothing);
    expect(find.textContaining('砝码还不够'), findsOneWidget);
    await weigh(t, [1, 3, 4, 5, 6], 2);
    expect(find.byKey(const Key('w-record')), findsOneWidget);
    expect(find.textContaining('横梁平衡了'), findsOneWidget);
    await tapKey(t, 'w-record');
    expect(find.byKey(const Key('w-recorded')), findsOneWidget);
    expect(find.textContaining('39.4'), findsWidgets);
    // 量体积：V0=30，V1=35。
    expect(find.byKey(const Key('w-cylinder')), findsOneWidget);
    await tapKey(t, 'w-vcheck');
    expect(find.textContaining('先把小金属块放进量筒'), findsOneWidget);
    await tapKey(t, 'w-put');
    // 默认读数 50：V0 减 20、V1 减 15。
    await tapKey(t, 'w-v0-m10');
    await tapKey(t, 'w-v0-m10');
    for (var i = 0; i < 15; i++) {
      await tapKey(t, 'w-v1-m1');
    }
    await tapKey(t, 'w-vcheck');
    expect(find.byKey(const Key('w-volume-done')), findsOneWidget);
    // 算密度
    await t.enterText(find.byKey(const Key('w-rho')), '7.9');
    await tapKey(t, 'w-rcheck');
    expect(find.textContaining('最像「铁」'), findsOneWidget);
    // 鉴宝
    await tapKey(t, 'w-fake');
    expect(find.byKey(const Key('w-tip')), findsOneWidget);
    expect(find.byKey(const Key('w-solved')), findsNothing);
    expect(done, isEmpty);
    await tapKey(t, 'w-real');
    expect(find.byKey(const Key('w-solved')), findsOneWidget);
    expect(find.byKey(const Key('w-collected')), findsOneWidget);
    expect(done.single.hit, isTrue);
    expect(done.single.sceneId, 'w2');
    expect(done.single.templateId, 't6');
    expect(done.single.misses, 1);
    await tapKey(t, 'w-next');
    expect(find.byKey(const Key('w-finished')), findsOneWidget);
    expect(find.byKey(const Key('w-settlement')), findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../goldens/ph_in_83_weigh_settlement.png'),
    );
    await t.ensureVisible(find.byKey(const Key('physics-replay')));
    await t.tap(find.byKey(const Key('physics-replay')));
    await t.pump();
    expect(find.byKey(const Key('w-goal')), findsOneWidget);
    expect(done.length, 1);
  });

  Future<void> reachFinished(WidgetTester t, Widget w) async {
    tall(t);
    await t.pumpWidget(w);
    await weigh(t, [1, 3, 4, 5, 6], 2);
    await tapKey(t, 'w-record');
    await tapKey(t, 'w-put');
    await tapKey(t, 'w-v0-m10');
    await tapKey(t, 'w-v0-m10');
    for (var i = 0; i < 15; i++) {
      await tapKey(t, 'w-v1-m1');
    }
    await tapKey(t, 'w-vcheck');
    await t.enterText(find.byKey(const Key('w-rho')), '7.9');
    await tapKey(t, 'w-rcheck');
    await tapKey(t, 'w-real');
    await tapKey(t, 'w-next');
    expect(find.byKey(const Key('w-finished')), findsOneWidget);
  }

  testWidgets('过关考验：结算处接 TemplateChecks，答完只上报一次', (t) async {
    final bank = File(
      'assets/pep/g8a/data/ch06-mass-density.json',
    ).readAsStringSync();
    final mapping = File(
      'assets/pep/g8a/data/check_mapping.json',
    ).readAsStringSync();
    var passed = 0;
    await reachFinished(
      t,
      MaterialApp(
        home: T6WeighPage(
          sceneId: 'w2',
          source: src,
          tableSource: tableSrc,
          check: const CheckSpec(
            bankId: 'ch06-mass-density',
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
    while (passed == 0 && guard++ < 8) {
      await t.ensureVisible(find.byKey(const Key('checks-option-0')));
      await t.tap(find.byKey(const Key('checks-option-0')));
      await t.pump();
      await t.ensureVisible(find.byKey(const Key('checks-next')));
      await t.tap(find.byKey(const Key('checks-next')));
      await t.pump(const Duration(milliseconds: 300));
    }
    // 考验答完才进结算：考验题已收起，结算页出现。
    expect(passed, 1);
    expect(find.byKey(const Key('checks-option-0')), findsNothing);
    expect(find.byKey(const Key('w-settlement')), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('不传 check：结算页没有过关考验', (t) async {
    await reachFinished(t, host(sceneId: 'w2'));
    expect(find.byKey(const Key('checks-prompt')), findsNothing);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('砝码加多了：横梁偏右并提示；可撤回、可全部拿下', (t) async {
    tall(t);
    await t.pumpWidget(host(sceneId: 'w1'));
    BalancePainter painter() =>
        t.widget<CustomPaint>(find.byKey(const Key('w-balance'))).painter!
            as BalancePainter;
    expect(painter().tiltDeg, lessThan(0), reason: '空右盘：左盘重');
    // w1：27 g；砝码盒 [20,10,5,2,2,1]。放 20+10 → 30 > 27。
    await weigh(t, [0, 1], 0);
    expect(painter().tiltDeg, greaterThan(0));
    expect(find.textContaining('砝码加多了，横梁偏右'), findsOneWidget);
    expect(find.byKey(const Key('w-record')), findsNothing);
    await tapKey(t, 'w-undo');
    expect(
      find.byKey(const Key('w-weight-1')),
      findsOneWidget,
      reason: '撤回后回到砝码盒',
    );
    expect(painter().rightWeights, [20.0]);
    await weigh(t, [2, 3], 0); // 20+5+2 = 27
    expect(painter().tiltDeg, 0);
    expect(find.byKey(const Key('w-record')), findsOneWidget);
    await tapKey(t, 'w-clear');
    expect(painter().rightWeights, isEmpty);
    expect(find.byKey(const Key('w-record')), findsNothing);
  });

  testWidgets('拖砝码到右盘也能放进去', (t) async {
    tall(t);
    await t.pumpWidget(host(sceneId: 'w1'));
    final from = t.getCenter(find.byKey(const Key('w-weight-0')));
    final to =
        t.getCenter(find.byKey(const Key('w-balance'))) + const Offset(80, 0);
    await t.dragFrom(from, to - from);
    await t.pump();
    final p =
        t.widget<CustomPaint>(find.byKey(const Key('w-balance'))).painter!
            as BalancePainter;
    expect(p.rightWeights, [20.0]);
  });

  testWidgets('量体积连错 2 次：给出读数范围提示；读对后继续', (t) async {
    tall(t);
    await t.pumpWidget(host(sceneId: 'w1'));
    await weigh(t, [0, 2, 3], 0);
    await tapKey(t, 'w-record');
    await tapKey(t, 'w-put');
    await tapKey(t, 'w-vcheck');
    expect(find.textContaining('读数有点偏'), findsOneWidget);
    expect(find.byKey(const Key('w-hint')), findsNothing);
    await tapKey(t, 'w-vcheck');
    expect(find.byKey(const Key('w-hint')), findsOneWidget);
    expect(find.textContaining('V0 约在 39.0～41.0'), findsOneWidget);
    // w1：V0=40，V1=50；默认读数 50。
    await tapKey(t, 'w-v0-m10');
    await tapKey(t, 'w-vcheck');
    expect(find.byKey(const Key('w-volume-done')), findsOneWidget);
    // 算密度：算反了不过，再试可过；该关到此为止（goal: density）。
    await t.enterText(find.byKey(const Key('w-rho')), '0.4');
    await tapKey(t, 'w-rcheck');
    expect(find.textContaining('再算一次'), findsOneWidget);
    await tapKey(t, 'w-rcheck');
    expect(find.textContaining('27.0 ÷ 10'), findsOneWidget);
    await t.enterText(find.byKey(const Key('w-rho')), '2.7');
    await tapKey(t, 'w-rcheck');
    expect(find.byKey(const Key('w-solved')), findsOneWidget);
    expect(
      find.byKey(const Key('w-real')),
      findsNothing,
      reason: 'density 目标不鉴宝',
    );
  });

  testWidgets('假货：判「是假的」才算对，并说出更像哪种物质', (t) async {
    tall(t);
    await t.pumpWidget(host(sceneId: 'w3'));
    // w3：44.6 g = 20+20+2+2+0.6。
    await weigh(t, [1, 2, 5, 6], 3);
    await tapKey(t, 'w-record');
    await tapKey(t, 'w-put');
    await tapKey(t, 'w-v0-m10'); // 默认 50，V0 = 50 不变：先 −10 再 +10
    await tapKey(t, 'w-v0-p10');
    for (var i = 0; i < 5; i++) {
      await tapKey(t, 'w-v1-p1');
    }
    await tapKey(t, 'w-vcheck');
    await t.enterText(find.byKey(const Key('w-rho')), '8.9');
    await tapKey(t, 'w-rcheck');
    expect(find.textContaining('最像「铜」'), findsOneWidget);
    await tapKey(t, 'w-real');
    expect(find.byKey(const Key('w-solved')), findsNothing);
    await tapKey(t, 'w-fake');
    expect(find.textContaining('它不是金'), findsOneWidget);
  });

  testWidgets('readOnly：能称，但没有「记下质量」提交', (t) async {
    tall(t);
    await t.pumpWidget(host(sceneId: 'w1', mode: TemplateMode.readOnly));
    await weigh(t, [0, 2, 3], 0);
    expect(find.byKey(const Key('w-record')), findsNothing);
    expect(find.byKey(const Key('w-explain')), findsOneWidget);
    expect(find.textContaining('横梁平衡了'), findsOneWidget);
  });
}
