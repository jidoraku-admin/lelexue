import 'dart:io';
import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/pour_sort_model.dart';
import 'package:lelexue_chemistry/scoring/chemistry_scoring.dart';
import 'package:lelexue_chemistry/slices/pour_sort/collect_level_page.dart';
import 'package:shared/core/core.dart';

PourLevel _level() => parsePourLevels(
  File('assets/rj/g9a/data/chemistry_pour_sort.json').readAsStringSync(),
).firstWhere((l) => l.id == 'ps-u02-k001');

Future<void> _pump(WidgetTester t, {int seed = 1}) async {
  t.view.physicalSize = const Size(390, 844);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    MaterialApp(
      home: CollectLevelPage(
        key: UniqueKey(),
        scoring: ChemistryScoring(
          userId: UserId('u'),
          reviewInterval: const Duration(days: 3),
        ),
        level: _level(),
        random: Random(seed),
      ),
    ),
  );
}

/// 让时间走 [secs] 秒（分成小步，ticker 每步都刷新）。
Future<void> _wait(WidgetTester t, double secs) async {
  for (var i = 0; i < (secs / 0.25).ceil(); i++) {
    await t.pump(const Duration(milliseconds: 250));
  }
}

/// 与页面同一套随机序列：气泡刚好连续均匀的时刻（秒）。
double _evenAt(int seed) {
  final r = Random(seed);
  final air = 3 + r.nextInt(4);
  var at = 0.6;
  double? even;
  for (var i = 0; i < air + 2; i++) {
    if (i == air + 1) even = at;
    at += i < air - 1 ? 0.7 + r.nextDouble() * 1.4 : 0.45;
  }
  return even!;
}

String _msg(WidgetTester t) =>
    t.widget<Text>(find.byKey(const Key('col-msg'))).data!;

void main() {
  test('氧气收集关数据：mode=collect，带两道确认题，不含向上排空气法/验满', () {
    final l = _level();
    expect(l.mode, 'collect');
    expect(l.checks.length, 2);
    for (final c in l.checks) {
      expect(c.options.length, 3, reason: c.id);
    }
    expect(l.items.length, 6);
    final all = [
      l.explain,
      for (final i in l.items) '${i.label}${i.why}',
      for (final c in l.checks) '${c.question}${c.options}${c.hint}${c.why}',
    ].join();
    for (final w in ['向上排空气法', '验满', '大气泡', '比较纯净']) {
      expect(all.contains(w), isFalse, reason: w);
    }
  });

  testWidgets('刚开始就点「现在收集」：收早了，说明是装置里的空气，可以重来', (t) async {
    await _pump(t);
    await _wait(t, 1.0);
    await t.tap(find.byKey(const Key('col-now')));
    await t.pump();
    expect(_msg(t), contains('正在把集气瓶里的水排出来'));
    await _wait(t, 2.5);
    expect(_msg(t), contains('收早了'));
    expect(_msg(t), contains('装置里原来的空气'));
    expect(find.byKey(const Key('col-next')), findsNothing);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/collect_level_early.png'),
    );
    await t.tap(find.byKey(const Key('col-retry')));
    await t.pump();
    expect(find.byKey(const Key('col-now')), findsOneWidget);
    expect(_msg(t), contains('再看看'));
  });

  testWidgets('等气泡连续均匀再收集：收对了才能继续，两道确认题答完结算', (t) async {
    await _pump(t);
    await _wait(t, _evenAt(1) + 1.0);
    await t.tap(find.byKey(const Key('col-now')));
    await t.pump();
    await _wait(t, 2.5);
    expect(_msg(t), contains('✓'));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/collect_level_ok.png'),
    );
    await t.tap(find.byKey(const Key('col-next')));
    await t.pump();
    // 第一题：先选错，只给提示、不给答案；再选对。
    await t.tap(find.byKey(const Key('col-opt-insol-1')));
    await t.pump();
    expect(find.byKey(const Key('col-hint')), findsOneWidget);
    await t.tap(find.byKey(const Key('col-opt-insol-0')));
    await t.pump();
    expect(find.byKey(const Key('col-reason')), findsOneWidget);
    await t.tap(find.byKey(const Key('col-opt-pipe-0')));
    await t.pump();
    expect(find.byKey(const Key('chem-settlement')), findsOneWidget);
  });

  testWidgets('等太久才点：收晚了，气体从瓶口跑掉，要重来，并提示会少一颗星', (t) async {
    await _pump(t);
    await _wait(t, _evenAt(1) + 3.5 + 1.5);
    expect(_msg(t), contains('跑掉'));
    await t.tap(find.byKey(const Key('col-now')));
    await t.pump();
    await _wait(t, 2.5);
    expect(_msg(t), contains('收晚了'));
    expect(_msg(t), contains('少一颗星'));
    expect(find.byKey(const Key('col-next')), findsNothing);
    await t.tap(find.byKey(const Key('col-retry')));
    await t.pump();
    expect(_msg(t), contains('再看看'));
  });

  testWidgets('每一局空气气泡的个数不同：换种子，同一时刻已冒出的气泡数不同', (t) async {
    // 用「刚好能判为均匀」的最早时刻来区分：种子不同，这个时刻不同。
    Future<double> earliestOk(int seed) async {
      for (var secs = 3.0; secs < 20; secs += 0.5) {
        await _pump(t, seed: seed);
        await _wait(t, secs);
        await t.tap(find.byKey(const Key('col-now')));
        await t.pump();
        await _wait(t, 2.5);
        if (_msg(t).contains('✓')) return secs;
      }
      return -1;
    }

    final seen = <double>{};
    for (final seed in [1, 2, 3, 4, 5, 6]) {
      final v = await earliestOk(seed);
      expect(v, greaterThan(0));
      seen.add(v);
    }
    expect(seen.length, greaterThan(1));
  });
}
