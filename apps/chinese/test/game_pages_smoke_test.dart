// CH-90：语文每个重做游戏页的冒烟测试（390、1280 宽）：能打开、内容不空白、能玩到结算页。
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/domain/char_build_data.dart';
import 'package:lelexue_chinese/domain/radical_pick_adapter.dart';
import 'package:lelexue_chinese/domain/reading_session.dart';
import 'package:lelexue_chinese/domain/sentence_fill_adapter.dart';
import 'package:lelexue_chinese/domain/unit_data.dart';
import 'package:lelexue_chinese/domain/word_chain_session.dart';
import 'package:lelexue_chinese/domain/word_tile_adapter.dart';
import 'package:lelexue_chinese/domain/word_tile_data.dart';
import 'package:lelexue_chinese/ui/char_build_page.dart';
import 'package:lelexue_chinese/ui/radical_pick_page.dart';
import 'package:lelexue_chinese/ui/reading_page.dart';
import 'package:lelexue_chinese/ui/sentence_fill_page.dart';
import 'package:lelexue_chinese/ui/word_chain_page.dart';
import 'package:lelexue_chinese/ui/word_road_page.dart';
import 'package:lelexue_chinese/ui/word_tile_page.dart';
import 'package:material_ui/material_ui.dart';

import 'volume_paths.dart';

Map<String, dynamic> _json(String name) =>
    jsonDecode(File('$testVolumeDir/$name').readAsStringSync())
        as Map<String, dynamic>;

ChineseUnitData _unit() =>
    ChineseUnitData.fromJson(_json('chinese-unit1.json'));

const _sizes = <String, Size>{'390': Size(390, 844), '1280': Size(1280, 800)};

/// 页面不空白：有文字，且至少有一个可点控件。
void _expectNotBlank(WidgetTester tester) {
  expect(tester.takeException(), isNull);
  final texts = tester
      .widgetList<Text>(find.byType(Text))
      .where(
        (t) => (t.data ?? t.textSpan?.toPlainText() ?? '').trim().isNotEmpty,
      );
  expect(texts, isNotEmpty, reason: '整屏没有任何文字');
  final taps = find.byWidgetPredicate(
    (w) => w is InkWell || w is GestureDetector || w is Draggable,
  );
  expect(taps, findsWidgets, reason: '没有任何可操作控件');
}

void _smoke(String name, Widget Function() build) {
  for (final e in _sizes.entries) {
    testWidgets('$name @${e.key} 能打开且不空白', (tester) async {
      tester.view.physicalSize = e.value;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(home: build()));
      await tester.pump();
      _expectNotBlank(tester);
    });
  }
}

void main() {
  _smoke(
    '偏旁选字',
    () => RadicalPickPage(
      config: buildRadicalPickConfig(_unit(), (_) {}, random: Random(3)),
    ),
  );
  _smoke(
    '句中选词填空',
    () => SentenceFillPage(config: buildSentenceFillConfig(_unit(), (_) {})),
  );
  _smoke(
    '阅读选择',
    () => ReadingPage(
      data: ReadingData.fromJson(
        _json('chinese-unit1.json')['stepD_reading'] as Map<String, dynamic>,
      ),
      onAnswer: (_) {},
    ),
  );
  _smoke(
    '字形拼合',
    () => CharBuildPage(
      items: parseCharBuildItems(_json('chinese-unit1-charbuild-items.json')),
      onAnswer: (_) {},
    ),
  );
  _smoke(
    '词语接龙',
    () => WordChainPage(
      rounds: parseWordChainRounds(_json('chinese-unit1-wordchain-items.json')),
      onAnswer: (_) {},
    ),
  );
  _smoke(
    '词牌搭路',
    () => WordRoadPage(
      rounds: parseWordChainRounds(_json('chinese-unit1-wordchain-items.json')),
      onAnswer: (_) {},
    ),
  );
  _smoke(
    '词卡拖拼',
    () => WordTilePage(
      items: wordTileFromUnitRecords(_unit().sentenceFills),
      onAnswer: (_) {},
    ),
  );

  for (final e in _sizes.entries) {
    testWidgets('词卡拖拼 @${e.key} 玩到结算页', (tester) async {
      tester.view.physicalSize = e.value;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final items = [
        WordTileItem(
          id: 'a',
          sentence: '他___地跑',
          candidates: ['飞快', '慢慢', '高兴'],
          answers: ['飞快'],
        ),
      ];
      var done = false;
      await tester.pumpWidget(
        MaterialApp(
          home: WordTilePage(
            items: items,
            onAnswer: (_) {},
            onComplete: () => done = true,
          ),
        ),
      );
      await tester.tap(find.byKey(const ValueKey('wt-word-飞快')));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('wt-confirm')));
      await tester.pump();
      expect(done, isTrue);
      expect(find.text('你用对了 1 个词'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('词牌搭路 @${e.key} 玩到结算页', (tester) async {
      tester.view.physicalSize = e.value;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final rounds = parseWordChainRounds(
        _json('chinese-unit1-wordchain-items.json'),
      ).take(1).toList();
      var done = false;
      await tester.pumpWidget(
        MaterialApp(
          home: WordRoadPage(
            rounds: rounds,
            onAnswer: (_) {},
            onComplete: () => done = true,
          ),
        ),
      );
      final r = rounds.first;
      for (final c in r.hand) {
        if (c.key == r.start.key) {
          await tester.tap(find.byKey(ValueKey('road-tap-${c.id}')));
          await tester.pump();
        }
      }
      await tester.tap(find.byKey(const ValueKey('road-next-btn')));
      await tester.pump();
      expect(done, isTrue);
      expect(find.text('你接对了 1 条路'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
