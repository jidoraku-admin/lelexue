import 'pair_play_helper.dart';
import 'volume_paths.dart';

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/domain/chinese_progress.dart';
import 'package:lelexue_chinese/domain/unit_data.dart';
import 'package:lelexue_chinese/domain/lesson_progress.dart';
import 'package:lelexue_chinese/domain/mastery.dart';
import 'package:lelexue_chinese/domain/radical_pick_adapter.dart';
import 'package:lelexue_chinese/domain/textbook_toc.dart';
import 'package:lelexue_chinese/domain/word_chain_session.dart';
import 'package:lelexue_chinese/entry.dart';
import 'package:lelexue_chinese/ui/story_page.dart';
import 'package:lelexue_chinese/data/story_loader.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/user_id.dart';
import 'package:shared/progress/progress_store.dart';
import 'package:shared/widgets/widgets.dart'
    show LessonCard;
import 'package:lelexue_chinese/ui/lesson_lights.dart' show LessonLights;

// CH-63-c：入口 单元 → 课 → 该课掌握步骤；题目按 lesson 筛选；进度按课记录并兼容旧进度。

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

Widget _app(ProgressStorage storage, {String user = 'lesson-u'}) => MaterialApp(
  home: ChineseEntry(
    userId: UserId(user),
    tocLoader: () async => _toc,
    onExit: () {},
    loader: () async => _unit(1),
    onAnswer: (_) {},
    storyLoader: (c) async =>
        StoryChapter(chapter: c, lesson: 'x', lines: const ['第一句', '第二句']),
    wordChainLoader: () async => _chain(1),
    masteryLoader: () async => _mastery(),
    unitLoader: (n) async => _unit(n),
    unitWordChainLoader: (n) async => _chain(n),
    storage: storage,
  ),
);

void main() {
  group('按课筛选（数据）', () {
    test('第 2 单元：课次来自题目 lesson 字段，forLesson 只留该课的题', () {
      final d = _unit(2);
      expect(d.lessonNos, containsAll([4, 5, 6, 7]));
      for (final l in d.lessonNos) {
        final f = d.forLesson(l);
        for (final p in f.matchPairs) {
          expect(d.lessons[p.id], l);
        }
        for (final q in f.sentenceFills) {
          expect(d.lessons[q.id], l);
        }
        for (final t in f.fallingTargets) {
          expect(d.lessons[t.id], l);
        }
      }
      // 第 7 课找字：目标取该课的「扌」字，干扰项不含同偏旁字。
      final f7 = d.forLesson(7);
      expect(f7.fallingTargets, isNotEmpty);
      // CH-94：第 2 单元找字改为字形辨认（选本课要认的字），干扰为他课字。
      expect(f7.fallingQuestion, contains('要认的字'));
      expect(f7.fallingDistractors.every((x) => x.radical == '他课字'), isTrue);
    });

    test('偏旁选字按课出题，干扰项取本单元其他偏旁的字', () {
      final d = _unit(2);
      final qs = buildRadicalPickQuestions(d, lesson: 6);
      final cards = d.cardsOfLesson(6);
      expect(qs.length, cards.length);
      expect(qs.map((q) => q.answer.id), containsAll(cards.map((c) => c.id)));
      for (final q in qs) {
        expect(q.options.length, greaterThanOrEqualTo(2));
      }
    });

    test('接龙题带 lesson，按课筛选', () {
      final rounds = _chain(1);
      expect(rounds.every((r) => r.lesson != null), isTrue);
      expect(rounds.where((r) => r.lesson == 1), isNotEmpty);
      expect(
        rounds.where((r) => r.lesson == 1).length,
        lessThan(rounds.length),
      );
    });
  });

  group('进度口径', () {
    test('旧整单元步骤名只读映射为每课对应步骤已完成', () {
      expect(lessonStepDone({'match'}, 3, 'match'), isTrue);
      expect(lessonStepDone({'match'}, 3, 'radical'), isFalse);
      expect(lessonStepDone({'lesson3.radical'}, 3, 'radical'), isTrue);
      expect(lessonStepDone({'lesson3.radical'}, 2, 'radical'), isFalse);
    });

    test('课星级为六步平均向下取整', () {
      expect(lessonStars([3, 3, 3, 3, 3, 3]), 3);
      expect(lessonStars([3, 3, 3, 3, 3, 0]), 2);
      expect(lessonStars([]), 0);
    });

    test('单元完成：旧七步全通的用户不回退；新口径需每课一步 + 阅读', () {
      expect(unitCompleteByLessons(chineseSteps.toSet(), [1, 2, 3]), isTrue);
      expect(
        unitCompleteByLessons(
          {'reading', 'lesson1.match', 'lesson2.match', 'lesson3.radical'},
          [1, 2, 3],
        ),
        isTrue,
      );
      expect(
        unitCompleteByLessons({'reading', 'lesson1.match'}, [1, 2, 3]),
        isFalse,
      );
      expect(
        unitCompleteByLessons(
          {'lesson1.match', 'lesson2.match', 'lesson3.match'},
          [1, 2, 3],
        ),
        isFalse,
        reason: '没有单元阅读不算完成',
      );
    });
  });

  group('入口', () {
    for (final w in [390.0, 1280.0]) {
      testWidgets('CH-89：宽 ${w.toInt()} 下点第 1 课（课卡文字与卡片坐标）都进入课内', (t) async {
        await t.binding.setSurfaceSize(Size(w, 2400));
        addTearDown(() => t.binding.setSurfaceSize(null));
        await t.pumpWidget(_app(InMemoryProgressStorage()));
        await t.pumpAndSettle();
        final label = _toc.lessonsOf(_toc.unitNumbers[0]).first.label;
        // 1) 点课卡上的课名文字
        await t.tap(
          find.descendant(
            of: find.byKey(const ValueKey('lesson-1')),
            matching: find.text(label),
          ),
        );
        await t.pumpAndSettle();
        expect(find.byKey(const ValueKey('lesson-heading')), findsOneWidget);
        await t.tap(find.byKey(const ValueKey('lesson-back')));
        await t.pumpAndSettle();
        // 2) 点卡片中心坐标（模拟自动点测按坐标点击）
        await t.tapAt(t.getCenter(find.byKey(const ValueKey('lesson-1'))));
        await t.pumpAndSettle();
        expect(find.byKey(const ValueKey('lesson-heading')), findsOneWidget);
      });
    }

    testWidgets('单元页列出每课；点课进入该课六步；没有题的步骤置灰', (t) async {
      await t.binding.setSurfaceSize(const Size(900, 2400));
      addTearDown(() => t.binding.setSurfaceSize(null));
      await t.pumpWidget(_app(InMemoryProgressStorage()));
      await t.pumpAndSettle();
      for (final l in _toc.lessonsOf(1)) {
        expect(find.byKey(ValueKey('lesson-${l.no}')), findsOneWidget);
      }
      // 每课是共用 LessonCard，学、练、闯三盏灯新用户全灭；学科页有教材横幅。
      expect(find.byKey(const ValueKey('unit-banner')), findsOneWidget);
      for (final l in _toc.lessonsOf(1)) {
        expect(
          find.descendant(
            of: find.byKey(ValueKey('lesson-${l.no}')),
            matching: find.byType(LessonLights),
          ),
          findsOneWidget,
        );
      }
      expect(
        find.descendant(
          of: find.byType(LessonLights),
          matching: find.byWidgetPredicate(
            (w) => w.key is ValueKey<String> &&
                (w.key! as ValueKey<String>).value.endsWith('-on'),
          ),
        ),
        findsNothing,
      );
      // 单元页不再直接列六步，只有单元阅读。
      expect(find.byKey(const ValueKey('step-match')), findsNothing);
      expect(find.byKey(const ValueKey('step-reading')), findsOneWidget);

      // 闯＝本课剧情：点「闯」灯直接打开本课剧情章，不进课页（有学数据时「练」灯才会提示「先学完再练」）。
      Finder lamp(String n) => find.descendant(
        of: find.byKey(const ValueKey('lesson-lights-2')),
        matching: find.byKey(ValueKey('lamp-tap-$n')),
      );
      await t.tap(lamp('闯'));
      await t.pump();
      await t.pumpAndSettle();
      expect(find.byType(StoryPage), findsOneWidget);
      expect(find.byKey(const ValueKey('lesson-heading')), findsNothing);
      t.state<NavigatorState>(find.byType(Navigator).first).pop();
      await t.pumpAndSettle();
      await t.pumpAndSettle(const Duration(seconds: 6));
      // 本测试没有「学」数据，练不被「先学」拦住：点「练」灯直接进课页。
      await t.tap(lamp('练'));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('lesson-heading')), findsOneWidget);
      for (final s in chineseLessonSteps) {
        expect(find.byKey(ValueKey('step-$s')), findsOneWidget, reason: s);
      }
      // 第 2 课偏旁选字尚无题（缺口由 CH-63-b 补）：置灰并提示。
      final d = _unit(1);
      final hasRadical = d.cardsOfLesson(2).isNotEmpty;
      final btn = t.widget<LessonCard>(
        find.byKey(const ValueKey('step-radical')),
      );
      expect(btn.onTap == null, !hasRadical);
      await t.tap(find.byKey(const ValueKey('lesson-back')));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('lesson-1')), findsOneWidget);
    });

    testWidgets('完成某课一步：写入 lesson<N>.<step>，不写旧键', (t) async {
      await t.binding.setSurfaceSize(const Size(900, 2400));
      addTearDown(() => t.binding.setSurfaceSize(null));
      final storage = InMemoryProgressStorage();
      await t.pumpWidget(_app(storage));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('lesson-1')));
      await t.pumpAndSettle();
      final d = _unit(1).forLesson(1);
      await t.tap(find.byKey(const ValueKey('step-match')));
      await t.pumpAndSettle();
      await playPairEliminate(t, [for (final p in d.matchPairs) p.id]);
      await t.tap(find.byKey(const Key('lesson-close')));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('step-match-done')), findsOneWidget);
      final repo = ChineseProgressRepository(
        storage,
        userId: UserId('lesson-u'),
      );
      final steps = (await repo.load(1)).completedSteps;
      expect(steps, contains('lesson1.match'));
      expect(steps, isNot(contains('match')));
      // 其他课不受影响。
      await t.tap(find.byKey(const ValueKey('lesson-back')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('lesson-3')));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('step-match-todo')), findsOneWidget);
    });

    testWidgets('旧进度（整单元步骤）：每课对应步骤显示已完成，旧值不被改写', (t) async {
      await t.binding.setSurfaceSize(const Size(900, 2400));
      addTearDown(() => t.binding.setSurfaceSize(null));
      final storage = InMemoryProgressStorage();
      final repo = ChineseProgressRepository(
        storage,
        userId: UserId('lesson-u'),
      );
      await repo.completeStep(1, 'match');
      await t.pumpWidget(_app(storage));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('lesson-3')));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('step-match-done')), findsOneWidget);
      expect(find.byKey(const ValueKey('step-radical-todo')), findsOneWidget);
      expect((await repo.load(1)).completedSteps, {'match'});
    });

    testWidgets('旧进度七步全通：单元仍为完成，第 2 单元仍开放', (t) async {
      await t.binding.setSurfaceSize(const Size(900, 2400));
      addTearDown(() => t.binding.setSurfaceSize(null));
      final storage = InMemoryProgressStorage();
      final repo = ChineseProgressRepository(
        storage,
        userId: UserId('lesson-u'),
      );
      for (final s in chineseSteps) {
        await repo.completeStep(1, s);
      }
      await t.pumpWidget(_app(storage));
      await t.pumpAndSettle();
      expect(
        find.text('${chineseUnitLabel(_toc.unitNumbers[0])} ✓'),
        findsOneWidget,
      );
      expect(find.text(chineseUnitLabel(_toc.unitNumbers[1])), findsOneWidget);
    });
  });
}
