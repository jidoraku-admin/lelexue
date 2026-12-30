import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/domain/lesson_learn.dart';
import 'package:lelexue_chinese/domain/lesson_progress.dart';
import 'package:lelexue_chinese/domain/unit_data.dart';
import 'package:lelexue_chinese/entry.dart';
import 'package:lelexue_chinese/ui/learn_page.dart';
import 'package:lelexue_chinese/ui/pair_eliminate_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/subject_code.dart';
import 'package:shared/core/user_id.dart';

import 'toc_fixture.dart';
import 'volume_paths.dart';

/// CH-66-b：先学后练框架（课页第一步为「学」、门槛、小检查回看、要点卡册）。
UnitLearn _learn() => UnitLearn.fromJson(
  jsonDecode(File('$testVolumeDir/chinese-learn-unit1.json').readAsStringSync())
      as Map<String, dynamic>,
);

Widget _app({bool unlockAll = false}) => MaterialApp(
  home: ChineseEntry(
    tocLoader: testTocLoader,
    userId: UserId('u-learn'),
    onExit: () {},
    loader: () async => ChineseUnitData.fromJson(
      jsonDecode(File('$testVolumeDir/chinese-unit1.json').readAsStringSync())
          as Map<String, dynamic>,
    ),
    onAnswer: (_) {},
    storyLoader: (_) async => throw UnimplementedError(),
    unlockAll: unlockAll,
    unitLearnLoader: (_) async => _learn(),
  ),
);

bool _need({bool data = true, Set<String> done = const {}, bool all = false}) =>
    practiceNeedsLearn(
      hasLearnData: data,
      done: done,
      lesson: 1,
      unlockAll: all,
    );

void main() {
  group('门槛口径', () {
    final l = _learn().forLesson(1)!;
    test('未学且有数据：需要先学；全部解锁、无数据、已学都不拦', () {
      expect(_need(), isTrue);
      expect(_need(all: true), isFalse);
      expect(_need(data: false), isFalse);
      expect(_need(done: {lessonStepKey(1, chineseLearnStep)}), isFalse);
      expect(_need(done: {lessonStepKey(1, 'match')}), isFalse);
    });
    test('learn 不进入六步，星级与单元完成判定不变', () {
      expect(chineseLessonSteps, isNot(contains(chineseLearnStep)));
    });
    test('小检查：答对 null，答错回到指定屏', () {
      final c = l.screens.firstWhere((s) => s.isCheck);
      expect(checkReplayTarget(c, c.answerIndex!, 5), isNull);
      final wrong = (c.answerIndex! + 1) % c.options.length;
      expect(checkReplayTarget(c, wrong, 5), c.replayScreen);
    });
  });

  testWidgets('课页第一项为「学」；未学时点练习先进学习关；学完后要点入卡册', (t) async {
    await t.binding.setSurfaceSize(const Size(800, 900));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(_app());
    await t.pumpAndSettle();
    // 单元页最上方有「看故事」卡片时（只在单元页出现，课页不出现），第 1 课可能
    // 落在首屏之下：先滚到再点。进课后第一项仍须是「学」。
    await t.scrollUntilVisible(
      find.byKey(const ValueKey('lesson-1')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('lesson-1')));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('unit-story-film')), findsNothing);
    expect(find.byKey(const ValueKey('step-learn-todo')), findsOneWidget);

    await t.scrollUntilVisible(
      find.byKey(const ValueKey('step-match')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('step-match')));
    await t.pumpAndSettle();
    expect(find.byType(LearnPage), findsOneWidget);
    expect(find.byType(PairEliminatePage), findsNothing);

    final screens = _learn().forLesson(1)!.screens;
    for (final s in screens) {
      if (s.isCheck) {
        final wrong = (s.answerIndex! + 1) % s.options.length;
        await t.tap(find.byKey(ValueKey('learn-option-$wrong')));
        await t.pump();
        expect(find.byKey(const ValueKey('learn-check-wrong')), findsOneWidget);
        await t.tap(find.byKey(ValueKey('learn-option-${s.answerIndex}')));
        await t.pump();
        expect(find.byKey(const ValueKey('learn-check-right')), findsOneWidget);
      }
      await t.tap(find.byKey(const ValueKey('learn-next')));
      await t.pumpAndSettle();
    }
    expect(find.byKey(const ValueKey('learn-summary')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('learn-finish')));
    await t.pumpAndSettle();

    // 列表是懒加载的：先滚回顶部再核对「学」已完成（课内「练」末尾新增了找茬、连线入口）。
    await t.scrollUntilVisible(
      find.byKey(const ValueKey('step-learn-done')),
      -200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.byKey(const ValueKey('step-learn-done')), findsOneWidget);
    await t.scrollUntilVisible(
      find.byKey(const ValueKey('step-match')),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('step-match')));
    await t.pumpAndSettle();
    expect(find.byType(PairEliminatePage), findsOneWidget);
  });

  testWidgets('跳到要点可直接完成但不领卡', (t) async {
    await t.binding.setSurfaceSize(const Size(900, 1800));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(_app());
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('lesson-1')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('step-learn')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('learn-skip')));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('learn-summary')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('learn-finish')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('card-book')));
    await t.pumpAndSettle();
    expect(find.byType(KnowledgeCardBookPage), findsOneWidget);
    expect(find.byKey(const ValueKey('card-1')), findsNothing);
    expect(find.byKey(const ValueKey('card-locked-1')), findsOneWidget);
  });

  testWidgets('LELEXUE_UNLOCK_ALL：练习不被拦，课页仍有「学」', (t) async {
    await t.binding.setSurfaceSize(const Size(900, 1800));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(_app(unlockAll: true));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('lesson-1')));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('step-learn')), findsOneWidget);
    await t.scrollUntilVisible(
      find.byKey(const ValueKey('step-match')),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('step-match')));
    await t.pumpAndSettle();
    expect(find.byType(PairEliminatePage), findsOneWidget);
    // 练习页顶部保留「先去学」：点后进学习关，返回仍在练习页。
    await t.tap(find.byKey(const ValueKey('practice-go-learn')));
    await t.pumpAndSettle();
    expect(find.byType(LearnPage), findsOneWidget);
    await t.tap(find.byKey(const Key('lesson-close')));
    await t.pumpAndSettle();
    expect(find.byType(PairEliminatePage), findsOneWidget);
  });

  testWidgets('答错带「回到学习」：跳到对应屏，返回仍在练习页', (t) async {
    await t.binding.setSurfaceSize(const Size(900, 1800));
    addTearDown(() => t.binding.setSurfaceSize(null));
    final data = ChineseUnitData.fromJson(
      jsonDecode(File('$testVolumeDir/chinese-unit1.json').readAsStringSync())
          as Map<String, dynamic>,
    );
    final a = data.matchPairs[0];
    final b = data.matchPairs[1];
    await t.pumpWidget(_app(unlockAll: true));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('lesson-1')));
    await t.pumpAndSettle();
    await t.scrollUntilVisible(
      find.byKey(const ValueKey('step-match')),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('step-match')));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('back-to-learn')), findsNothing);

    await t.tap(find.byKey(ValueKey('pair-pick-${a.id}')));
    await t.pump();
    await t.tap(find.byKey(ValueKey('pair-tap-${b.id}')));
    await t.pump();
    expect(find.byKey(const ValueKey('back-to-learn')), findsOneWidget);

    await t.tap(find.byKey(const ValueKey('back-to-learn')));
    await t.pumpAndSettle();
    final want = learnScreenIndexFor(_learn().forLesson(1)!, 'char');
    final count = _learn().forLesson(1)!.screens.length + 1;
    expect(find.byType(LearnPage), findsOneWidget);
    expect(find.text('第 ${want + 1} / $count 屏'), findsOneWidget);

    await t.tap(find.byKey(const Key('lesson-close')));
    await t.pumpAndSettle();
    expect(find.byType(PairEliminatePage), findsOneWidget);
  });

  testWidgets('没有学习数据的单元不拦练习、不显示「学」', (t) async {
    await t.binding.setSurfaceSize(const Size(900, 1800));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(
      MaterialApp(
        home: buildSubjectEntry(
          tocLoader: testTocLoader,
          userId: UserId('u-nolearn'),
          subject: SubjectCode.chinese,
          onExit: () {},
          unitLearnLoader: (_) async => null,
        ),
      ),
    );
    await t.pumpAndSettle();
    // 真实资源读取不走假时钟：给它一点真实时间，再继续排帧（题库加了知识点字段后文件更大，时序更紧）。
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 800)),
    );
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('lesson-1')));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('step-learn')), findsNothing);
  });
}
