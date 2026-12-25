import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/ch06_density_observation.dart';
import 'package:lelexue_physics/ch06_density_observation_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/game_kit/engines.dart';
import 'package:shared/game_kit/game_kit.dart';

import 'support/settlement_expect.dart';

void main() {
  final src = File('assets/pep/g8a/data/ch06-observation-density.json')
      .readAsStringSync();
  final data = parseDensityData(src);

  test('数据：3 道排序，3 至 8 项，id 集合一致，groups 合法', () {
    expect(data.sorts.length, 3);
    expect([for (final s in data.sorts) s.stars], [2, 3, 3]);
    for (final s in data.sorts) {
      expect(s.items.length, inInclusiveRange(3, 8));
      expect(s.expectedOrder.toSet(), {for (final i in s.items) i.id});
      for (final i in s.items) {
        expect(i.label, isNotEmpty);
        expect(i.hint, isNotEmpty);
      }
      // 框架自身会校验 groups 连续性与重叠。
      final e = SortEngine()..start(s.toConfig(onAnswer: (_) {}));
      expect(e.order, isNot(s.expectedOrder));
    }
  });

  test('小石块：称质量与读 V1 可互换，其余顺序固定', () {
    final s = data.sorts.first;
    SortEngine e() => SortEngine()..start(s.toConfig(onAnswer: (_) {}));
    for (final order in [
      ['level', 'mass', 'v1', 'v2', 'calc'],
      ['level', 'v1', 'mass', 'v2', 'calc'],
    ]) {
      final x = e();
      for (var i = 0; i < order.length; i++) {
        x.move(x.order.indexOf(order[i]), i);
      }
      expect(x.submit().completed, isTrue, reason: '$order');
    }
    final bad = e();
    for (final (i, id) in ['level', 'v1', 'v2', 'mass', 'calc'].indexed) {
      bad.move(bad.order.indexOf(id), i);
    }
    expect(bad.submit().inPlace['mass'], isFalse);
  });

  test('密度由读数推出', () {
    expect(data.sorts[0].reading.density, closeTo(2.7, 1e-9));
    expect(data.sorts[1].reading.density, closeTo(1.2, 1e-9));
    expect(data.sorts[2].reading.mass, 36);
    expect(densityConclusion(data.sorts[0], data), contains('2.70 g/cm³'));
  });

  test('预测小题 5 道，答案下标在范围内，选项互不相同', () {
    expect(data.predictions.length, 5);
    for (final p in data.predictions) {
      expect(p.options.toSet().length, p.options.length);
      expect(p.answer, inInclusiveRange(0, p.options.length - 1));
      expect(p.isCorrect(p.answer), isTrue);
      expect(p.isCorrect((p.answer + 1) % p.options.length), isFalse);
    }
  });

  testWidgets('先预测后排序；答错不卡关；全对后对照并上报', (tester) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final answers = <GameAnswer>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Ch06DensityObservationPage(source: src, onAnswer: answers.add),
      ),
    );
    expect(find.byKey(const Key('sort-level')), findsNothing);
    for (var i = 0; i < data.predictions.length; i++) {
      // 第 1 题故意选错，不影响继续。
      final pick = i == 0 ? 1 : data.predictions[i].answer;
      await tester.tap(find.byKey(Key('dens-opt-$pick')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('dens-pred-next')));
      await tester.pump();
    }
    for (final s in data.sorts) {
      expect(find.byKey(Key('sort-${s.items.first.id}')), findsOneWidget);
      // 排序时就能看到实验台示意图（天平、量筒）。
      expect(find.byKey(const Key('dens-bench')), findsOneWidget);
      // 选择排序：逐位点选两项互换。
      for (var pos = 0; pos < s.expectedOrder.length; pos++) {
        final ids = [for (final i in s.items) i.id]
          ..sort(
            (a, b) => tester
                .getTopLeft(find.byKey(Key('sort-$a')))
                .dy
                .compareTo(tester.getTopLeft(find.byKey(Key('sort-$b'))).dy),
          );
        if (ids[pos] == s.expectedOrder[pos]) continue;
        await tester.tap(find.byKey(Key('sort-${ids[pos]}')));
        await tester.pump();
        await tester.tap(find.byKey(Key('sort-${s.expectedOrder[pos]}')));
        await tester.pump();
      }
      await tester.tap(find.text('检查'));
      await tester.pump();
      expect(find.byKey(const Key('dens-conclusion')), findsOneWidget);
      await tester.tap(find.byKey(const Key('dens-sort-next')));
      await tester.pump();
    }
    expectSettlementShown();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/ph_in_83_density_settlement.png'),
    );
    expect(find.textContaining('预测答对 4/5'), findsOneWidget);
    expect(answers.where((a) => a.correct).length, 3);
  });
}
