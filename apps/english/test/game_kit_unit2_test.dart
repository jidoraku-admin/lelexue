import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/english_game_adapter.dart';
import 'package:lelexue_english/domain/game_kit_bridge.dart';
import 'package:lelexue_english/domain/unit.dart';
import 'package:shared/game_kit/engines.dart';

/// S-29-a（game-kit-english-migration 第 3 节第 3 条）：
/// 第二单元只导入数据，经同一套桥接层与共通引擎即可运行配对、下落、出牌，不改任何代码。
void main() {
  final j = jsonDecode(
    File('assets/data/pep/unit2.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final words = [
    for (final w in j['words'] as List)
      Word.fromJson(w as Map<String, dynamic>),
  ];
  final items = wordsToItems(words);

  test('第二单元词条全部映射为 kit 条目且 id 唯一', () {
    expect(items.length, greaterThanOrEqualTo(10));
    expect(items.map((i) => i.id).toSet().length, items.length);
  });

  test('配对：第二单元全部词配对成功', () {
    final scorer = EnglishKitScorer();
    final engine = MatchEngine(random: Random(1))
      ..start(buildMatchConfig(items, scorer.call));
    for (final item in items) {
      final a = engine.cards.indexWhere((c) => c.pairId == item.id);
      final b = engine.cards.lastIndexWhere((c) => c.pairId == item.id);
      engine.select(a);
      expect(engine.select(b), isTrue, reason: item.id);
    }
    expect(engine.finished, isTrue);
    expect(scorer.wrongIds, isEmpty);
  });

  test('下落：第二单元目标词全部接住获胜', () {
    final scorer = EnglishKitScorer();
    final half = items.length ~/ 2;
    final cfg = buildFallingConfig(
      targets: items.sublist(0, half),
      distractors: items.sublist(half),
      onAnswer: scorer.call,
    );
    final engine = FallingChoiceEngine()..start(cfg);
    for (final t in cfg.targets) {
      expect(engine.catchItem(t), isTrue, reason: t.id);
    }
    expect(engine.won, isTrue);
  });

  test('出牌：第二单元可建立手牌与起始牌', () {
    final cfg = buildCardPlayConfig(
      hand: items.sublist(1, 8),
      start: items[0],
      onAnswer: EnglishKitScorer().call,
    );
    final engine = CardPlayEngine()..start(cfg);
    expect(engine.started, isTrue);
  });
}
