import 'volume_paths.dart';

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/domain/lesson_learn.dart';
import 'package:lelexue_chinese/domain/textbook_toc.dart';
import 'package:lelexue_chinese/domain/unit_data.dart';
import 'package:lelexue_chinese/domain/word_chain_session.dart';
import 'package:lelexue_chinese/domain/word_tile_adapter.dart';
import 'package:lelexue_chinese/domain/mastery.dart';
import 'package:lelexue_chinese/entry.dart';
import 'package:lelexue_chinese/ui/pair_eliminate_page.dart';
import 'package:lelexue_chinese/ui/radical_grid_page.dart';
import 'package:lelexue_chinese/ui/word_tile_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/user_id.dart';
import 'package:shared/progress/progress_store.dart';

// CH-103：重做游戏页（配对消除、词卡拖拼、配对消除·字词）接进课页的冒烟测试。

Map<String, dynamic> _json(String path) =>
    jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;

final _toc = TextbookToc.fromJson(_json('$testVolumeDir/toc.json'));
UnitLearn _learn(int n) =>
    UnitLearn.fromJson(_json('$testVolumeDir/chinese-learn-unit$n.json'));

ChineseUnitData _unit(int n) =>
    ChineseUnitData.fromJson(_json('$testVolumeDir/chinese-unit$n.json'));
List<WordChainRound> _chain(int n) => parseWordChainRounds(
  _json('$testVolumeDir/chinese-unit$n-wordchain-items.json'),
);

void main() {
  final cases = <String, Type>{
    'game-pair-word-1': PairEliminatePage,
    // CH-211：字音连线、句中用词并入「巩固」步骤（带进度与星级），字音字形辨认改「找字」格子。
    'step-match': PairEliminatePage,
    'step-sentence': WordTilePage,
    'step-radical': RadicalGridPage,
  };
  for (final c in cases.entries) {
    testWidgets('第 1 课入口 ${c.key} 能打开游戏页', (t) async {
      await t.binding.setSurfaceSize(const Size(900, 2400));
      addTearDown(() => t.binding.setSurfaceSize(null));
      await t.pumpWidget(
        MaterialApp(
          home: ChineseEntry(
            userId: UserId('game-entry-u'),
            tocLoader: () async => _toc,
            onExit: () {},
            loader: () async => _unit(1),
            onAnswer: (_) {},
            storyLoader: (_) async => throw UnimplementedError(),
            wordChainLoader: () async => _chain(1),
            masteryLoader: () async => ChineseMastery.fromJson(
              _json('mastery-rules/chinese.json'),
              _json('mastery-rules/chinese-xp.json'),
            ),
            unitLoader: (n) async => _unit(n),
            unitWordChainLoader: (n) async => _chain(n),
            storage: InMemoryProgressStorage(),
            unitLearnLoader: (n) async => _learn(n),
            unlockAll: true,
          ),
        ),
      );
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('lesson-1')));
      await t.pumpAndSettle();
      // 教材点数据异步读入，字词配对入口等它到位。
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 300)),
      );
      await t.pumpAndSettle();
      final f = find.byKey(ValueKey(c.key));
      await t.ensureVisible(f);
      await t.tap(f);
      // 碎片拼词、交叉填字的手指引导会一直循环动画，不能 pumpAndSettle。
      if (c.key.startsWith('game-fragment') ||
          c.key.startsWith('game-crossword')) {
        await t.pump();
        await t.pump(const Duration(milliseconds: 600));
      } else {
        await t.pumpAndSettle();
      }
      expect(find.byType(c.value), findsOneWidget);
    });
  }

  testWidgets('CH-131：课内「练」游戏入口排在选择题步骤之前', (t) async {
    await t.binding.setSurfaceSize(const Size(900, 2400));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(
      MaterialApp(
        home: ChineseEntry(
          userId: UserId('game-order-u'),
          tocLoader: () async => _toc,
          onExit: () {},
          loader: () async => _unit(1),
          onAnswer: (_) {},
          storyLoader: (_) async => throw UnimplementedError(),
          wordChainLoader: () async => _chain(1),
          masteryLoader: () async => ChineseMastery.fromJson(
            _json('mastery-rules/chinese.json'),
            _json('mastery-rules/chinese-xp.json'),
          ),
          unitLoader: (n) async => _unit(n),
          unitWordChainLoader: (n) async => _chain(n),
          storage: InMemoryProgressStorage(),
          unitLearnLoader: (n) async => _learn(n),
          unlockAll: true,
        ),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('lesson-1')));
    await t.pumpAndSettle();
    // 教材点数据异步读入，字词配对入口等它到位。
    for (var i = 0; i < 25; i++) {
      if (find
          .byKey(const ValueKey('game-pair-word-1'))
          .evaluate()
          .isNotEmpty) {
        break;
      }
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)),
      );
      await t.pumpAndSettle();
    }
    double y(String k) => t.getTopLeft(find.byKey(ValueKey(k))).dy;
    expect(y('practice-play-title'), lessThan(y('game-pair-word-1')));
    expect(y('game-pair-word-1'), lessThan(y('practice-review-title')));
    // CH-211：与步骤重复的「玩一玩」配对消除、词卡拖拼已并入步骤，不再重复出现。
    expect(find.byKey(const ValueKey('game-pair-1')), findsNothing);
    expect(find.byKey(const ValueKey('game-tile-1')), findsNothing);
    expect(y('practice-review-title'), lessThan(y('step-match')));
    // 课后题要点入口也在「巩固」之前（若本课有课后题数据）。
    final ac = find.byKey(const ValueKey('step-after-class'));
    if (ac.evaluate().isNotEmpty) {
      expect(y('step-after-class'), lessThan(y('practice-review-title')));
    }
    // 园地字卡入口也在「巩固」之前（若本单元有园地数据）。
    final gd = find.byKey(const ValueKey('step-garden'));
    if (gd.evaluate().isNotEmpty) {
      expect(y('step-garden'), lessThan(y('practice-review-title')));
    }
  });

  testWidgets('词牌搭路不在「玩一玩」里，只留巩固里的「词语接龙练习」步骤', (t) async {
    await t.binding.setSurfaceSize(const Size(900, 2400));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(
      MaterialApp(
        home: ChineseEntry(
          userId: UserId('game-road-gone-u'),
          tocLoader: () async => _toc,
          onExit: () {},
          loader: () async => _unit(1),
          onAnswer: (_) {},
          storyLoader: (_) async => throw UnimplementedError(),
          wordChainLoader: () async => _chain(1),
          masteryLoader: () async => ChineseMastery.fromJson(
            _json('mastery-rules/chinese.json'),
            _json('mastery-rules/chinese-xp.json'),
          ),
          unitLoader: (n) async => _unit(n),
          unitWordChainLoader: (n) async => _chain(n),
          storage: InMemoryProgressStorage(),
          unitLearnLoader: (n) async => _learn(n),
        ),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('lesson-1')));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('game-road-1')), findsNothing);
    expect(find.text('玩一玩：词牌搭路'), findsNothing);
    expect(find.byKey(const ValueKey('step-wordchain')), findsOneWidget);
    expect(find.text('词语接龙练习'), findsOneWidget);
  });

  testWidgets('CH-131：从课内「练」的「词语接龙练习」步骤进去，能玩到结算', (t) async {
    await t.binding.setSurfaceSize(const Size(900, 2400));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(
      MaterialApp(
        home: ChineseEntry(
          userId: UserId('game-road-play-u'),
          tocLoader: () async => _toc,
          onExit: () {},
          loader: () async => _unit(1),
          onAnswer: (_) {},
          storyLoader: (_) async => throw UnimplementedError(),
          wordChainLoader: () async => _chain(1),
          masteryLoader: () async => ChineseMastery.fromJson(
            _json('mastery-rules/chinese.json'),
            _json('mastery-rules/chinese-xp.json'),
          ),
          unitLoader: (n) async => _unit(n),
          unitWordChainLoader: (n) async => _chain(n),
          storage: InMemoryProgressStorage(),
          unitLearnLoader: (n) async => _learn(n),
          unlockAll: true,
        ),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('lesson-1')));
    await t.pumpAndSettle();
    final f = find.byKey(const ValueKey('step-wordchain'));
    await t.ensureVisible(f);
    await t.tap(f);
    await t.pumpAndSettle();
    final all = _chain(1);
    for (var guard = 0; guard < 60; guard++) {
      if (find.byKey(const ValueKey('road-result')).evaluate().isNotEmpty) {
        break;
      }
      final next = find.byKey(const ValueKey('road-next-btn'));
      if (next.evaluate().isNotEmpty) {
        await t.ensureVisible(next);
        await t.tap(next);
        await t.pump();
        continue;
      }
      for (final r in all) {
        for (final c in r.hand) {
          final tile = find.byKey(ValueKey('road-tap-${c.id}'));
          if (c.key == r.start.key && tile.evaluate().isNotEmpty) {
            await t.tap(tile);
            await t.pump();
          }
        }
      }
    }
    expect(find.byKey(const ValueKey('road-result')), findsOneWidget);
  });

  testWidgets('CH-131：从课内「练」进配对消除，能玩到结算', (t) async {
    await t.binding.setSurfaceSize(const Size(900, 2400));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(
      MaterialApp(
        home: ChineseEntry(
          userId: UserId('game-pair-play-u'),
          tocLoader: () async => _toc,
          onExit: () {},
          loader: () async => _unit(1),
          onAnswer: (_) {},
          storyLoader: (_) async => throw UnimplementedError(),
          wordChainLoader: () async => _chain(1),
          masteryLoader: () async => ChineseMastery.fromJson(
            _json('mastery-rules/chinese.json'),
            _json('mastery-rules/chinese-xp.json'),
          ),
          unitLoader: (n) async => _unit(n),
          unitWordChainLoader: (n) async => _chain(n),
          storage: InMemoryProgressStorage(),
          unitLearnLoader: (n) async => _learn(n),
          unlockAll: true,
        ),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('lesson-1')));
    await t.pumpAndSettle();
    final f = find.byKey(const ValueKey('step-match'));
    await t.ensureVisible(f);
    await t.tap(f);
    await t.pumpAndSettle();
    var groupsSeen = 0;
    for (final p in _unit(1).matchPairs) {
      final pick = find.byKey(ValueKey('pair-pick-${p.id}'));
      if (pick.evaluate().isEmpty) continue;
      await t.tap(pick);
      await t.pump();
      await t.tap(find.byKey(ValueKey('pair-tap-${p.id}')));
      await t.pumpAndSettle();
      // CH-137：每组 6 对，组间点「下一组」。
      final next = find.byKey(const ValueKey('pair-next-group'));
      if (next.evaluate().isNotEmpty) {
        groupsSeen++;
        await t.tap(next);
        await t.pumpAndSettle();
      }
    }
    if (_unit(1).matchPairs.length > 6) expect(groupsSeen, greaterThan(0));
    expect(find.byKey(const ValueKey('session-result')), findsOneWidget);
  });

  testWidgets('CH-131：从课内「练」进词卡拖拼，能玩到结算', (t) async {
    await t.binding.setSurfaceSize(const Size(900, 2400));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(
      MaterialApp(
        home: ChineseEntry(
          userId: UserId('game-tile-play-u'),
          tocLoader: () async => _toc,
          onExit: () {},
          loader: () async => _unit(1),
          onAnswer: (_) {},
          storyLoader: (_) async => throw UnimplementedError(),
          wordChainLoader: () async => _chain(1),
          masteryLoader: () async => ChineseMastery.fromJson(
            _json('mastery-rules/chinese.json'),
            _json('mastery-rules/chinese-xp.json'),
          ),
          unitLoader: (n) async => _unit(n),
          unitWordChainLoader: (n) async => _chain(n),
          storage: InMemoryProgressStorage(),
          unitLearnLoader: (n) async => _learn(n),
          unlockAll: true,
        ),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('lesson-1')));
    await t.pumpAndSettle();
    final f = find.byKey(const ValueKey('step-sentence'));
    await t.ensureVisible(f);
    await t.tap(f);
    await t.pumpAndSettle();
    final items = wordTileFromUnitRecords(_unit(1).sentenceFills);
    var guard = 0;
    while (find.text('再玩一组').evaluate().isEmpty && guard++ < 200) {
      final next = find.text('下一组');
      if (next.evaluate().isNotEmpty) {
        await t.tap(next);
        await t.pumpAndSettle();
        continue;
      }
      final shown =
          (t.widget(find.byKey(const ValueKey('wt-sentence'))) as Text).data;
      final item = items.firstWhere((i) => i.sentence == shown);
      for (final a in item.answers) {
        await t.tap(find.byKey(ValueKey('wt-word-$a')));
        await t.pump();
      }
      await t.tap(find.byKey(const ValueKey('wt-confirm')));
      await t.pumpAndSettle();
    }
    expect(find.text('再玩一组'), findsOneWidget);
  });
}
