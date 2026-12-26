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
      // 水到空气那题多一个「反向延长线」槽；玻璃砖那题只拼入射、法线、折射 3 个槽。
      expect(b.slots.length, b.id == 'refr-pool' ? 4 : 3);
      expect(b.parts.length, b.id == 'refr-pool' ? 6 : 5);
      expect(b.parts.every((p) => p.label.isNotEmpty), isTrue);
      DragBuildEngine().start(buildRefractionConfig(data, b, onAnswer: (_) {}));
    }
  });

  test('池底硬币那一题：光从水射向空气，应远离法线偏折（PH-IN-109）', () {
    final pool = data.builds.first;
    expect(pool.id, 'refr-pool');
    expect(pool.from, '水');
    expect(pool.to, '空气');
    expect(data.bendFor(pool.from, pool.to), 'away');
    expect(pool.slots.firstWhere((s) => s.id == 'incident').label, contains('水中'));
    expect(pool.slots.firstWhere((s) => s.id == 'refracted').label, contains('空气中'));
  });

  test('judge：折射光线的偏折方向要与介质一致（水到空气远离、空气到玻璃向法线）', () {
    final b = data.builds.first;
    final cfg = buildRefractionConfig(data, b, onAnswer: (_) {});
    final right = 'p-${data.bendFor(b.from, b.to)}';
    final good = <String, String>{
      'incident': 'p-incident',
      'normal': 'p-normal',
      'refracted': right,
      'apparent': 'p-apparent',
    };
    expect(cfg.judge!(good).correct, isTrue);
    final bad = Map<String, String>.of(good)
      ..['refracted'] = right == 'p-toward' ? 'p-away' : 'p-toward';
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
    // 走查：预测前就要有折射示意图（分界面、法线、入射光线）。
    expect(find.byKey(const Key('refr-figure')), findsOneWidget);
    for (var i = 0; i < 2; i++) {
      await tester.tap(find.text('向法线偏折').first);
      await tester.pump();
      await tester.tap(find.byKey(const Key('refr-next')));
      await tester.pump();
    }
    for (var i = 0; i < 2; i++) {
      // 第 1 条光路（池底硬币，水到空气）远离法线；第 2 条（空气到玻璃）向法线。
      for (final (part, slot) in [
        ('p-incident', 'incident'),
        ('p-normal', 'normal'),
        (i == 0 ? 'p-away' : 'p-toward', 'refracted'),
        if (i == 0) ('p-apparent', 'apparent'),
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
    expect(find.textContaining('光路完成 2 / 2'), findsOneWidget);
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
              '{"bendRank": {}, "predictions": [], "builds": [], "texts": {}}',
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('关卡数据读取失败，请稍后再试。'), findsOneWidget);
  });
}
