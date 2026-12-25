import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/ch04_refraction_observation.dart';
import 'package:lelexue_physics/ch04_refraction_series_page.dart';
import 'package:material_ui/material_ui.dart';
import 'support/settlement_expect.dart';
import 'package:shared/game_kit/engines.dart';

void main() {
  final src = File('assets/pep/g8a/data/ch04-observation-refraction.json')
      .readAsStringSync();
  final data = parseRefractionData(src);

  test('偏折方向由介质数据推出', () {
    expect(data.bendFor('空气', '水'), 'toward');
    expect(data.bendFor('水', '空气'), 'away');
    expect(data.bendFor('水', '水'), 'straight');
    for (final p in data.predictions) {
      final ok = p.options.indexOf('向法线偏折');
      expect(data.isPredictionCorrect(p, ok), isTrue);
      expect(data.isPredictionCorrect(p, (ok + 1) % 3), isFalse);
    }
  });

  test('偏折选项文案来自数据：改 texts 即改文案', () {
    expect(data.bendOption('toward'), '向法线偏折');
    final changed = parseRefractionData(
      src.replaceAll('"bendToward": "向法线偏折"', '"bendToward": "靠近法线偏折"'),
    );
    expect(changed.bendOption('toward'), '靠近法线偏折');
    expect(changed.bendOption('away'), data.bendOption('away'));
  });

  test('每题 4 槽位、6 部件（2 个干扰项），引擎可启动', () {
    expect(data.builds.length, 2);
    for (final b in data.builds) {
      expect(b.slots.length, 4);
      expect(b.parts.length, 6);
      expect(b.parts.every((p) => p.label.isNotEmpty), isTrue);
      DragBuildEngine().start(buildRefractionConfig(data, b, onAnswer: (_) {}));
    }
  });

  test('judge：只有向法线偏折的折射光线才对', () {
    final b = data.builds.first;
    final cfg = buildRefractionConfig(data, b, onAnswer: (_) {});
    final good = <String, String>{
      'incident': 'p-incident',
      'normal': 'p-normal',
      'refracted': 'p-toward',
      'apparent': 'p-apparent',
    };
    expect(cfg.judge!(good).correct, isTrue);
    final bad = Map<String, String>.of(good)..['refracted'] = 'p-away';
    final r = cfg.judge!(bad);
    expect(r.correct, isFalse);
    expect(r.perSlot!['refracted'], isFalse);
    expect(r.perSlot!['normal'], isTrue);
    expect(cfg.judge!(<String, String>{}).correct, isFalse);
  });

  test('2★ 结算', () {
    expect(refractionStars(2, 2, 2, 2), 2);
    expect(refractionStars(1, 2, 2, 2), 1);
    expect(refractionStars(1, 2, 1, 2), 0);
  });

  testWidgets('整关：预测 2 题 + 点选拼 2 条光路，结算 2★', (tester) async {
    tester.view.physicalSize = const Size(900, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(home: Ch04RefractionSeriesPage(source: src)),
    );
    for (var i = 0; i < 2; i++) {
      await tester.tap(find.text('向法线偏折').first);
      await tester.pump();
      await tester.tap(find.byKey(const Key('refr-next')));
      await tester.pump();
    }
    for (var i = 0; i < 2; i++) {
      for (final (part, slot) in const [
        ('p-incident', 'incident'),
        ('p-normal', 'normal'),
        ('p-toward', 'refracted'),
        ('p-apparent', 'apparent'),
      ]) {
        await tester.tap(find.byKey(ValueKey('part-$part')));
        await tester.pump();
        await tester.tap(find.byKey(ValueKey('slot-$slot')));
        await tester.pump();
      }
      await tester.tap(find.text('检查'));
      await tester.pump();
      await tester.tap(find.byKey(const Key('refr-build-next')));
      await tester.pump();
    }
    expect(find.textContaining('获得 2★'), findsOneWidget);
    expectSettlementShown();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/ph_in_83_refraction_settlement.png'),
    );
  });

  testWidgets('读取失败时显示非空失败提示', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Ch04RefractionSeriesPage(
          loader: () async => throw Exception('读取失败'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('关卡数据读取失败，请稍后再试。'), findsOneWidget);
  });

  testWidgets('数据缺少 texts 键时显示失败提示而不是抛异常', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Ch04RefractionSeriesPage(
          loader: () async =>
              '{"indices": {}, "predictions": [], "builds": [], "texts": {}}',
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('关卡数据读取失败，请稍后再试。'), findsOneWidget);
  });
}
