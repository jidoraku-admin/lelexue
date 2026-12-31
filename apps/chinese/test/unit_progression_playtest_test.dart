import 'volume_paths.dart';

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/domain/unit_data.dart';
import 'package:lelexue_chinese/domain/mastery.dart';
import 'package:lelexue_chinese/domain/radical_pick_adapter.dart';
import 'package:lelexue_chinese/domain/word_tile_adapter.dart';
import 'package:lelexue_chinese/domain/word_tile_data.dart';
import 'package:lelexue_chinese/ui/word_road_page.dart';
import 'package:lelexue_chinese/domain/word_chain_session.dart';
import 'package:lelexue_chinese/data/story_loader.dart';
import 'package:lelexue_chinese/domain/textbook_toc.dart';
import 'package:lelexue_chinese/entry.dart';
import 'package:lelexue_chinese/ui/story_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/user_id.dart';
import 'package:shared/progress/progress_store.dart';
import 'package:shared/widgets/widgets.dart';

import 'pair_play_helper.dart';

// 全面自评（0053 第 2 条）脚本化试玩（非真人，0069）：
// 从语文入口开始，全对学生按顺序通关第 1 单元的 7 个步骤，
// 检查经验与星级、第 2 单元开放、换单元后题目与剧情随单元变化、重进入口进度保留。
// 记录见 apps/chinese/docs/selfassessment-full-2026-12-13.md。

Map<String, dynamic> _json(String path) =>
    jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;

final _toc = TextbookToc.fromJson(_json('$testVolumeDir/toc.json'));

ChineseUnitData _unit(int n) =>
    ChineseUnitData.fromJson(_json('$testVolumeDir/chinese-unit$n.json'));

List<WordChainRound> _chain(int n) => parseWordChainRounds(
  _json('$testVolumeDir/chinese-unit$n-wordchain-items.json'),
);

ChineseMastery _mastery() => ChineseMastery.fromJson(
  _json('mastery-rules/chinese.json'),
  _json('mastery-rules/chinese-xp.json'),
);

class _Student {
  _Student(this.t);
  final WidgetTester t;
  int answers = 0;

  bool has(String k) => find.byKey(ValueKey(k)).evaluate().isNotEmpty;

  Future<void> tapKey(String k) async {
    // 单元页顶部有「看故事」卡片时，靠下的入口（如单元阅读）可能还没建出来
    // （列表懒加载）：先滚到它，再照旧点。
    if (find.byKey(ValueKey(k)).evaluate().isEmpty) {
      await t.scrollUntilVisible(
        find.byKey(ValueKey(k)),
        200,
        scrollable: has('chinese-overview')
            ? find
                  .descendant(
                    of: find.byKey(const ValueKey('chinese-overview')),
                    matching: find.byType(Scrollable),
                  )
                  .first
            : find.byType(Scrollable).first,
      );
    }
    await t.ensureVisible(find.byKey(ValueKey(k)));
    await t.pumpAndSettle();
    await t.tap(find.byKey(ValueKey(k)));
    await t.pumpAndSettle();
  }

  Future<void> back() async {
    // 课内外框（CH-72）顶栏是 ✕（lesson-close），其余页面仍是返回箭头。
    final close = find.byKey(const Key('lesson-close'));
    if (close.evaluate().isNotEmpty) {
      await t.tap(close);
    } else {
      await t.pageBack();
    }
    await t.pumpAndSettle();
  }

  Future<void> match(ChineseUnitData d) async {
    await tapKey('step-match');
    await playPairEliminate(t, [for (final p in d.matchPairs) p.id]);
    answers += d.matchPairs.length;
    expect(find.byKey(const ValueKey('session-result')), findsOneWidget);
    await back();
  }

  Future<void> radical(ChineseUnitData d, int lesson) async {
    await tapKey('step-radical');
    // CH-211：本课带拼音的字够多时是「找字」格子：把读音对应的字都点出来。
    final grid = buildRadicalSoundGrid(d, (_) {}, lesson: lesson);
    if (grid != null) {
      for (final target in grid.config.targets) {
        await tapKey('pick-${target.id}');
        answers++;
      }
      expect(find.byKey(const ValueKey('pick-settlement')), findsOneWidget);
      await back();
      return;
    }
    for (final q in buildRadicalPickConfig(
      d,
      (_) {},
      lesson: lesson,
    ).questions) {
      await tapKey('option-${q.answer.id}');
      answers++;
    }
    expect(find.byType(FeedbackSheet), findsNothing); // CH-182③：结算页不叠绿条
    expect(find.byKey(const ValueKey('session-summary')), findsOneWidget);
    await back();
  }

  Future<void> fill(String step, List<dynamic> questions) async {
    await tapKey('step-$step');
    for (final q in questions) {
      await tapKey('sf-option-${q.answer.id}');
      answers++;
    }
    expect(find.byType(FeedbackSheet), findsNothing); // CH-182③：结算页不叠绿条
    expect(find.byKey(const ValueKey('session-summary')), findsOneWidget);
    await back();
  }

  Future<void> reading(ChineseUnitData d) async {
    await tapKey('step-reading');
    for (final q in d.reading.questions) {
      await tapKey('reading-option-${q.answerIndex}');
      answers++;
    }
    expect(find.byType(FeedbackSheet), findsNothing); // CH-182③：结算页不叠绿条
    expect(find.byKey(const ValueKey('session-summary')), findsOneWidget);
    await back();
  }

  Future<void> wordChain(
    List<WordChainRound> rounds,
    List<WordChainRound> unitRounds,
  ) async {
    // 词牌搭路：本课的路不足 5 条时用单元内其他课补（与入口一致）。
    // 入口每次随机取路与顺序：按屏幕上出现的牌找到当前这条路。
    final play = roadRoundsForPlay(rounds, unitRounds);
    await tapKey('step-wordchain');
    for (var r = 0; r < play.length; r++) {
      final cur = play.firstWhere(
        (x) =>
            x.hand.any((c) => c.key == x.start.key && has('road-tap-${c.id}')),
      );
      for (final c in cur.hand.where((c) => c.key == cur.start.key)) {
        await tapKey('road-tap-${c.id}');
        answers++;
      }
      expect(has('road-done'), isTrue);
      await tapKey('road-next-btn');
    }
    expect(has('road-settlement'), isTrue);
    await back();
  }

  /// 词卡拖拼：每组 6 句，逐句点出答案并确认，组间点「下一组」。
  Future<void> tiles(String step, List<WordTileItem> items) async {
    final play = items.take(12).toList();
    await tapKey('step-$step');
    for (var i = 0; i < play.length; i++) {
      await tapKey('wt-word-${play[i].answers.single}');
      await tapKey('wt-confirm');
      answers++;
      final groupEnd = (i + 1) % 6 == 0 && i + 1 < play.length;
      if (groupEnd) {
        await t.tap(find.text('下一组'));
        await t.pumpAndSettle();
      }
    }
    expect(has('wt-settlement'), isTrue);
    await back();
  }

  Future<void> falling(ChineseUnitData d) async {
    await t.ensureVisible(find.byKey(const ValueKey('step-falling')));
    await t.tap(find.byKey(const ValueKey('step-falling')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    // 找字：全部字静止排格（CH-61），逐个点出目标字。
    for (final x in d.fallingTargets) {
      await t.ensureVisible(find.byKey(ValueKey('pick-${x.id}')));
      await t.tap(find.byKey(ValueKey('pick-${x.id}')));
      answers++;
      await t.pump(const Duration(milliseconds: 300));
    }
    expect(find.byKey(const ValueKey('pick-settlement')), findsOneWidget);
    await back();
  }

  /// 通关一课：该课没有题的步骤（按钮置灰）跳过。
  Future<void> clearLesson(
    ChineseUnitData unit,
    List<WordChainRound> chain,
    int l,
  ) async {
    await tapKey('lesson-$l');
    final d = unit.forLesson(l);
    if (d.matchPairs.isNotEmpty) await match(d);
    if (unit.cardsOfLesson(l).isNotEmpty) await radical(unit, l);
    final rounds = chain.where((r) => r.lesson == l).toList();
    if (rounds.isNotEmpty) await wordChain(rounds, chain);
    if (wordTileFromUnitRecords(d.sentenceFills).isNotEmpty) {
      await tiles('sentence', wordTileFromUnitRecords(d.sentenceFills));
    }
    if (d.fallingTargets.isNotEmpty) await falling(d);
    if (wordTileFromUnitRecords(d.transferFills).isNotEmpty) {
      await tiles('transfer', wordTileFromUnitRecords(d.transferFills));
    }
    await tapKey('lesson-back');
  }

  Future<void> clearUnit(int n) async {
    final d = _unit(n);
    final chain = _chain(n);
    for (final l in _toc.lessonsOf(n)) {
      await clearLesson(d, chain, l.no);
    }
    await reading(d);
  }
}

Widget _app(ProgressStorage storage) => MaterialApp(
  home: ChineseEntry(
    // 本用例不测单元讲解片栏：用空表，避免影响单元页布局。
    unitFilmLoader: () async => const {},
    tocLoader: () async => _toc,
    userId: UserId('playtest-chinese'),
    onExit: () {},
    loader: () async => _unit(1),
    onAnswer: (_) {},
    storyLoader: (_) async => throw UnimplementedError(),
    wordChainLoader: () async => _chain(1),
    masteryLoader: () async => _mastery(),
    unitLoader: (n) async => _unit(n),
    unitWordChainLoader: (n) async => _chain(n),
    storage: storage,
    unitLearnLoader: (_) async => null,
  ),
);

void main() {
  testWidgets('全对学生：第 1 单元 7 步通关 → 获得经验 → 第 2 单元开放并可作答；重进保留', (t) async {
    await t.binding.setSurfaceSize(const Size(900, 2400));
    addTearDown(() => t.binding.setSurfaceSize(null));
    final storage = InMemoryProgressStorage();
    await t.pumpWidget(_app(storage));
    await t.pumpAndSettle();
    final s = _Student(t);

    expect(find.text(chineseUnitLabel(_toc.unitNumbers[1])), findsOneWidget);
    expect(find.byKey(const ValueKey('unit-lock')), findsWidgets);
    expect(find.textContaining('🔒'), findsNothing);
    await t.scrollUntilVisible(
      find.text('距下一级还差 100 经验'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('距下一级还差 100 经验'), findsOneWidget);
    final levelBefore = t.widget<LevelBadge>(find.byType(LevelBadge)).level;
    await t.drag(find.byType(Scrollable).first, const Offset(0, 5000));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('unit-2')));
    await t.pumpAndSettle();
    expect(
      find.text(
        '${_toc.volumeName} · ${chineseUnitLabel(_toc.unitNumbers[0])}',
      ),
      findsOneWidget,
      reason: '未开放的单元点不进去',
    );

    await s.clearUnit(1);
    debugPrint('[playtest] 第 1 单元作答 ${s.answers} 次');
    // 单元条和进度说明在页面顶部：先滑回顶部（列表懒加载，滑出屏的卡不在树里）。
    await t.drag(find.byType(ListView).first, const Offset(0, 5000));
    await t.pumpAndSettle();
    expect(find.textContaining('单元阅读已完成'), findsOneWidget);
    // 单元页末尾多了考试入口，页面更长；单元选择在最上面，先滚回顶部再核对。
    await t.drag(find.byType(Scrollable).first, const Offset(0, 5000));
    await t.pumpAndSettle();
    expect(
      find.text('${chineseUnitLabel(_toc.unitNumbers[0])} ✓'),
      findsOneWidget,
    );
    expect(find.text(chineseUnitLabel(_toc.unitNumbers[1])), findsOneWidget);
    final xpText = find.textContaining('距下一级还差');
    await t.scrollUntilVisible(
      xpText,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    final xpLine = t.widget<Text>(xpText).data!;
    debugPrint('[playtest] 第 1 单元后：$xpLine');
    // 经验可能恰好升到下一级且「还差」数与初始相同（如 150 经验），故同时看等级。
    final levelAfter = t.widget<LevelBadge>(find.byType(LevelBadge)).level;
    expect(
      xpLine != '距下一级还差 100 经验' || levelAfter > levelBefore,
      isTrue,
      reason: '全对通关应获得经验',
    );

    // 进入第 2 单元：题目与剧情随单元变化
    // CH-203：课卡下多了灯行，页面更长，先滚到单元选择再点。
    await t.drag(find.byType(Scrollable).first, const Offset(0, 5000));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('unit-2')));
    await t.pumpAndSettle();
    expect(
      find.text(
        '${_toc.volumeName} · ${chineseUnitLabel(_toc.unitNumbers[1])}',
      ),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('story-ch4')), findsNothing);
    expect(find.byKey(const ValueKey('story-ch1')), findsNothing);
    final before = s.answers;
    await s.tapKey('lesson-4');
    expect(find.byKey(const ValueKey('story-ch4')), findsOneWidget);
    await s.match(_unit(2).forLesson(4));
    debugPrint('[playtest] 第 2 单元字音配对作答 ${s.answers - before} 次');
    expect(find.byKey(const ValueKey('step-match-done')), findsOneWidget);
    // 课页只留本课，经验在单元页的进度卡里：回单元页再滚到它。
    await t.tap(find.byKey(const ValueKey('lesson-back')));
    await t.pumpAndSettle();
    await t.scrollUntilVisible(
      find.textContaining('距下一级还差'),
      300,
      scrollable: find
          .descendant(
            of: find.byKey(const ValueKey('chinese-overview')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    final xpNow = t.widget<Text>(find.textContaining('距下一级还差')).data!;
    debugPrint('[playtest] 第 2 单元字音配对后：$xpNow');

    // 重进入口：单元进度与经验保留
    await t.pumpWidget(const SizedBox());
    await t.pumpWidget(_app(storage));
    await t.pumpAndSettle();
    expect(
      find.text('${chineseUnitLabel(_toc.unitNumbers[0])} ✓'),
      findsOneWidget,
    );
    await t.scrollUntilVisible(
      find.textContaining('距下一级还差'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(t.widget<Text>(find.textContaining('距下一级还差')).data, xpNow);
  });

  testWidgets('剧情页逐句显示配图（第 1、4 章）', (t) async {
    StoryVoice.enabled = false;
    StoryPage.artPackage = null;
    addTearDown(() {
      StoryVoice.enabled = true;
      StoryPage.artPackage = 'lelexue_chinese';
    });
    for (final c in [1, 4]) {
      final ch = StoryChapter.fromJson(
        _json('$testVolumeDir/chinese-story-ch$c.json'),
      );
      await t.pumpWidget(
        MaterialApp(
          home: StoryPage(key: UniqueKey(), chapter: ch),
        ),
      );
      await t.pumpAndSettle();
      for (var i = 1; i <= ch.lines.length; i++) {
        expect(find.byKey(ValueKey('story-art-$c-$i')), findsOneWidget);
        expect(
          File('$testVolumeDir/art/story/ch$c/$c-$i.svg').existsSync(),
          isTrue,
        );
        await t.tap(find.byKey(const ValueKey('story-next')));
        await t.pumpAndSettle();
      }
    }
  });

  testWidgets('8 个单元的数据与接龙题都能被入口读取', (t) async {
    for (var n = 1; n <= _toc.unitCount; n++) {
      expect(_unit(n).unit, n);
      expect(_chain(n), isNotEmpty);
      expect(_toc.unit(n)!.stories, isNotEmpty);
      for (final c in _toc.unit(n)!.stories) {
        expect(
          File('$testVolumeDir/chinese-story-ch$c.json').existsSync(),
          isTrue,
        );
      }
    }
  });
}
