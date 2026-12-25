import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/ch05_lens_image_observation.dart';
import 'package:lelexue_physics/ch05_lens_image_observation_page.dart';
import 'package:shared/animation/animation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import 'support/settlement_expect.dart';

void main() {
  final data = parseLensData(
    File('assets/pep/g8a/data/ch05-observation-lens-image.json').readAsStringSync(),
  );

  // PH-IN-24：页面固定文案来自数据文件 texts。
  test('文案来自数据并代入占位符', () {
    expect(data.describe(data.resultFor(data.stageFor('A'))), '倒立、缩小、实像');
    expect(data.describe(data.resultFor(data.stageFor('D'))), '不成像（光线平行射出）');
    expect(data.text('stageChip', {'label': 'A', 'object': 30}), 'A：30 厘米');
    expect(
      data.conclusion(true, data.resultFor(data.stageFor('E'))),
      contains('虚像在光屏上接不到'),
    );
  });

  test('缺少文案键时报错', () {
    expect(
      () => parseLensData('{"focal":10,"stages":[],"questions":[],"texts":{}}'),
      throwsFormatException,
    );
  });

  test('各档成像性质由透镜公式推出', () {
    final a = data.resultFor(data.stageFor('A'));
    expect(a.size, LensSize.smaller);
    expect(a.upright, isFalse);
    expect(a.virtual, isFalse);
    expect(a.image, 15); // 一倍与二倍焦距之间
    final b = data.resultFor(data.stageFor('B'));
    expect(b.size, LensSize.same);
    expect(b.image, 20);
    final c = data.resultFor(data.stageFor('C'));
    expect(c.size, LensSize.larger);
    expect(c.image, 30); // 二倍焦距之外
    final dd = data.resultFor(data.stageFor('D'));
    expect(dd.imaged, isFalse);
    expect(dd.image, isNull);
    final e = data.resultFor(data.stageFor('E'));
    expect(e.upright, isTrue);
    expect(e.virtual, isTrue);
    expect(e.size, LensSize.larger);
  });

  test('预测三项都对才算正确，部分正确可高亮', () {
    final a = data.resultFor(data.stageFor('A'));
    expect(
      predictionAllCorrect(
        const LensPrediction(LensSize.smaller, false, false),
        a,
      ),
      isTrue,
    );
    final j = judgePrediction(
      const LensPrediction(LensSize.larger, false, false),
      a,
    );
    expect(j.size, isFalse);
    expect(j.upright, isTrue);
    expect(j.virtual, isTrue);
    expect(
      predictionAllCorrect(
        const LensPrediction(LensSize.larger, false, false),
        a,
      ),
      isFalse,
    );
  });

  test('至少调 3 档才可对照', () {
    expect(canCompare({'A', 'B'}), isFalse);
    expect(canCompare({'A', 'B', 'C'}), isTrue);
  });

  test('2★ 与 3★ 各 5 道小题，4 个互不相同选项，答案下标在范围内', () {
    expect(data.questions.where((q) => q.star == 2).length, 5);
    expect(data.questions.where((q) => q.star == 3).length, 5);
    for (final q in data.questions) {
      expect(q.options.toSet().length, 4);
      expect(q.answer, inInclusiveRange(0, 3));
      expect(q.isCorrect(q.answer), isTrue);
      expect(q.isCorrect((q.answer + 1) % 4), isFalse);
    }
  });

  testWidgets('先预测、调 3 档后才能对照', (tester) async {
    tester.view.physicalSize = const Size(800, 2000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(home: Ch05LensImageObservationPage(data: data)),
    );
    expect(find.byKey(const Key('lens-set-A')), findsNothing);
    await tester.tap(find.byKey(const Key('lens-size-smaller')));
    await tester.tap(find.byKey(const Key('lens-upright-false')));
    await tester.tap(find.byKey(const Key('lens-virtual-false')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('lens-submit')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('lens-set-A')));
    await tester.tap(find.byKey(const Key('lens-set-B')));
    await tester.pump();
    expect(
      tester
          .widget<LxButton>(find.byKey(const Key('lens-compare')))
          .onPressed,
      isNull,
    );
    await tester.tap(find.byKey(const Key('lens-set-E')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('lens-compare')));
    await tester.pump();
    expect(find.textContaining('预测正确'), findsOneWidget);
    // PH-IN-83：走到结算页能看到乐乐、星级、下一步。
    expect(find.byKey(const Key('ch5l-settlement')), findsOneWidget);
    expectSettlementShown();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/ph_in_83_lens_settlement.png'),
    );
  });

  test('封装接入：无后端时键可用并回退 widget', () {
    final s = buildLensAnimationService();
    expect(s.isAvailable(kLensSimKey), isTrue);
    final h = s.create(kLensSimKey);
    expect(h.kind, AnimationKind.simulation);
    h.play();
    expect(h.playState, AnimationPlayState.playing);
    h.dispose();
  });

  testWidgets('调档时经封装播放模拟，仍显示回退图示', (tester) async {
    tester.view.physicalSize = const Size(800, 2000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(home: Ch05LensImageObservationPage(data: data)),
    );
    await tester.tap(find.byKey(const Key('lens-size-smaller')));
    await tester.tap(find.byKey(const Key('lens-upright-false')));
    await tester.tap(find.byKey(const Key('lens-virtual-false')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('lens-submit')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('lens-set-C')));
    await tester.pump();
    expect(find.byKey(const Key('lens-diagram')), findsOneWidget);
  });
}
