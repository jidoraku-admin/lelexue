// CH-86 要求页 03：词牌搭路页面测试（规则测试沿用 word_chain_*_test）。

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/domain/word_chain_rule.dart';
import 'package:lelexue_chinese/domain/word_chain_session.dart';
import 'package:lelexue_chinese/ui/word_road_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/game_kit/game_kit.dart';
import 'package:shared/widgets/widgets.dart' show SettlementPanel;

import 'volume_paths.dart';

List<WordChainRound> _unit(int n) => parseWordChainRounds(
  jsonDecode(
    File('$testVolumeDir/chinese-unit$n-wordchain-items.json')
        .readAsStringSync(),
  ) as Map<String, dynamic>,
);

Widget _app(List<WordChainRound> rounds, List<GameAnswer> got) => MaterialApp(
  home: WordRoadPage(rounds: rounds, onAnswer: got.add),
);

Finder _tap(String id) => find.byKey(ValueKey('road-tap-$id'));

/// 把本题所有能接的牌点完（点牌与拖放走同一入口）。
Future<void> _finishRoad(WidgetTester tester, WordChainRound r) async {
  for (var i = 0; i < r.hand.length; i++) {
    final c = r.hand[i];
    if (c.key == r.start.key) {
      await tester.tap(_tap(c.id));
      await tester.pump();
    }
  }
}

void main() {
  testWidgets('铺路格数 = 已接牌数；接不上弹回不铺', (tester) async {
    tester.view.physicalSize = const Size(800, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final got = <GameAnswer>[];
    final r = _unit(1).first;
    await tester.pumpWidget(_app([r], got));
    expect(find.byKey(const ValueKey('road-cell-0')), findsNothing);
    final wrong = r.hand.firstWhere((c) => c.key != r.start.key);
    await tester.tap(_tap(wrong.id));
    await tester.pump();
    expect(find.byKey(const ValueKey('road-bounce')), findsOneWidget);
    expect(got.single.correct, isFalse);
    // 没铺：下一格仍是空格（拖放目标）。
    expect(find.byKey(const ValueKey('road-next')), findsOneWidget);
    final good = r.hand.where((c) => c.key == r.start.key).toList();
    await tester.tap(_tap(good.first.id));
    await tester.pump();
    expect(find.text(good.first.word), findsWidgets);
    expect(got.where((a) => a.correct).length, 1);
  });

  testWidgets('拖放：把可接的牌拖到下一格铺路', (tester) async {
    tester.view.physicalSize = const Size(800, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final got = <GameAnswer>[];
    final r = _unit(1).first;
    await tester.pumpWidget(_app([r], got));
    final good = r.hand.firstWhere((c) => c.key == r.start.key);
    await tester.drag(
      find.byKey(ValueKey('road-card-${good.id}')),
      tester.getCenter(find.byKey(const ValueKey('road-next'))) -
          tester.getCenter(find.byKey(ValueKey('road-card-${good.id}'))),
    );
    await tester.pumpAndSettle();
    expect(got.single.correct, isTrue);
  });

  testWidgets('连错 2 次高亮可接牌（边框变粗），仍无扣分控件', (tester) async {
    tester.view.physicalSize = const Size(800, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final r = _unit(1).first;
    await tester.pumpWidget(_app([r], []));
    final wrong = r.hand.firstWhere((c) => c.key != r.start.key);
    await tester.tap(_tap(wrong.id));
    await tester.pump();
    await tester.tap(_tap(wrong.id));
    await tester.pump();
    final good = r.hand.firstWhere((c) => c.key == r.start.key);
    final box = tester.widget<Container>(
      find.descendant(of: _tap(good.id), matching: find.byType(Container)),
    );
    final border = (box.decoration as BoxDecoration).border as Border;
    expect(border.top.width, 3);
  });

  testWidgets('全部铺完过桥，结束说「你接对了 N 条路」', (tester) async {
    tester.view.physicalSize = const Size(800, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final rounds = _unit(1);
    var completed = false;
    await tester.pumpWidget(
      MaterialApp(
        home: WordRoadPage(
          rounds: rounds,
          onAnswer: (_) {},
          onComplete: () => completed = true,
        ),
      ),
    );
    final ordered = orderRoadRounds(rounds);
    for (final r in ordered) {
      await _finishRoad(tester, r);
      expect(find.byKey(const ValueKey('road-done')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('road-next-btn')));
      await tester.pump();
    }
    expect(completed, isTrue);
    expect(find.text('你接对了 ${rounds.length} 条路'), findsOneWidget);
    // CH-139：统一结算页 golden。
    expect(find.byType(SettlementPanel), findsOneWidget);
    await expectLater(
      find.byType(SettlementPanel),
      matchesGoldenFile('goldens/ch139_word_road_settlement.png'),
    );
  });

  test('CH-136 ②：每次最多 5 条路，本课不足由单元补', () {
    final unit = _unit(1);
    final got = roadRoundsForPlay([unit.first], unit);
    expect(got.first, unit.first);
    expect(got.length, unit.length < 5 ? unit.length : 5);
  });

  test('一局五条路：不同接龙字优先，同一个字不占多条（复验 凉 占 3/5）', () {
    WordChainRound r(String id, String key) => WordChainRound(
      id: id,
      start: WordCard(id: 's$id', word: '词$key', key: key),
      hand: const [],
    );
    final lesson = [
      r('1', '凉'),
      r('2', '凉'),
      r('3', '秋'),
      r('4', '凉'),
      r('5', '树'),
      r('6', '雨'),
      r('7', '叶'),
    ];
    final got = roadRoundsForPlay(lesson, lesson);
    expect(got.map((e) => e.start.key).toSet().length, 5);
    expect(got.length, 5);
  });

  test('互为反向的同一条路（秋天→秋风、秋风→秋天）一局只出一条', () {
    WordChainRound r(String id, String start, String link) => WordChainRound(
      id: id,
      start: WordCard(id: 's$id', word: start, key: '秋'),
      hand: [
        WordCard(id: 'h$id', word: link, key: '秋'),
        WordCard(id: 'x$id', word: '雨水', key: '雨'),
      ],
    );
    final rounds = [r('1', '秋天', '秋风'), r('2', '秋风', '秋天')];
    final got = roadRoundsForPlay(rounds, rounds);
    expect(got.length, 1);
  });

  test('同接龙字连续不超 3 条', () {
    final base = _unit(1).first;
    final many = [
      for (var i = 0; i < 6; i++)
        WordChainRound(id: 'a$i', start: base.start, hand: base.hand),
      for (var i = 0; i < 3; i++)
        WordChainRound(
          id: 'b$i',
          start: const WordCard(id: 'bs', word: '快乐', key: '乐'),
          hand: const [WordCard(id: 'bh', word: '音乐', key: '乐')],
        ),
    ];
    final out = orderRoadRounds(many);
    expect(out.length, many.length);
    var run = 1;
    for (var i = 1; i < out.length; i++) {
      run = out[i].start.key == out[i - 1].start.key ? run + 1 : 1;
      expect(run, lessThanOrEqualTo(3));
    }
  });

  for (final n in [1, 2]) {
    testWidgets('数据驱动：unit$n 每条路都能铺通', (tester) async {
      tester.view.physicalSize = const Size(800, 3000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final rounds = _unit(n);
      await tester.pumpWidget(_app(rounds, []));
      for (final r in orderRoadRounds(rounds)) {
        await _finishRoad(tester, r);
        expect(find.byKey(const ValueKey('road-done')), findsOneWidget);
        await tester.tap(find.byKey(const ValueKey('road-next-btn')));
        await tester.pump();
      }
      expect(find.byKey(const ValueKey('road-result')), findsOneWidget);
    });
  }
}
