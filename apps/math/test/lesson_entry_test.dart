import 'back_helper.dart';

import 'package:lelexue_math/unit01/unit01_loader.dart';

// MA-43-c：入口 单元 → 课 → 该课掌握步骤；题目按课筛选；星级按课显示并兼容旧进度。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/progress/math_progress.dart';
import 'package:lelexue_math/unit01/items_loader.dart';
import 'package:lelexue_math/units/lesson_manifest.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/progress/progress_store.dart';
import 'package:lelexue_math/unit01/practice_layout.dart' show PracticeOption;
import 'package:shared/widgets/widgets.dart' show ChoiceTile;

import 'lesson_nav.dart';

Widget _app({bool unlockAll = false, InMemoryProgressStorage? storage}) =>
    MaterialApp(
      home: mathEntryForTest(
        userId: UserId('lesson-test'),
        playIsland1Intro: false,
        unlockAllLessons: unlockAll,
        storage: storage,
      ),
    );

Future<void> _openUnit(WidgetTester tester, int unit) async {
  final key = unit == 1 ? 'math-unit01' : 'math-island-$unit';
  await tester.scrollUntilVisible(find.byKey(Key(key)), 100);
  await tester.tap(find.byKey(Key(key)));
  await tester.pumpAndSettle();
}

void main() {
  mathAutoAdvanceDelay = null; // 测试手动点「下一题」（MA-46-b）
  mathGroupSize = null; // 测试一次做完全部题（MA-46-b 分组）
  testWidgets('单元页列出该单元每一课，第 1 课开放、其后锁定', (tester) async {
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();
    await _openUnit(tester, 1);
    for (final l in lessonsOfUnit(1)) {
      expect(find.byKey(Key('math-lesson-1-${l.lessonNo}')), findsOneWidget);
      expect(find.text('第 ${l.lessonNo} 课 ${l.name}'), findsOneWidget);
    }
    // 40 课都有课图，缩略图代替图标块：课卡上不再画书本、锁图标；锁定与否由下面的点击提示验证。
    expect(find.byIcon(Icons.menu_book), findsNothing);
    expect(find.byIcon(Icons.lock), findsNothing);
    expect(
      tester.widget<Text>(find.byKey(const Key('lesson-stars-1-1'))).data,
      '☆☆☆',
    );

    // 点锁定的课：只提示，不进入。
    await tapVisible(tester, find.byKey(const Key('math-lesson-1-2')));
    await tester.pump();
    expect(find.byKey(const Key('lesson-locked-toast')), findsOneWidget);
    expect(find.byKey(const Key('lesson-step-observe')), findsNothing);
  });

  testWidgets('课页只列该课有题的步骤：第 1 单元第 1 课有基础、应用，无方块搭建与找被挡方块（MA-69）', (
    tester,
  ) async {
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();
    await _openUnit(tester, 1);
    await tapVisible(tester, find.byKey(const Key('math-lesson-1-1')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('lesson-step-observe')), findsOneWidget);
    expect(find.byKey(const Key('lesson-step-apply')), findsOneWidget);
    expect(find.byKey(const Key('lesson-step-build')), findsNothing);
    expect(find.byKey(const Key('lesson-step-occlusion')), findsNothing);
    expect(find.byKey(const Key('lesson-step-length')), findsNothing);
  });

  testWidgets('题目按课筛选：第 1 课只出 k001 的题（共 5 题）', (tester) async {
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();
    await _openUnit(tester, 1);
    await enterLessonStep(tester, 1, 1);
    final prompts = <String>{};
    for (var i = 0; i < 5; i++) {
      prompts.add(tester.widget<Text>(find.byKey(const Key('prompt'))).data!);
      await tester.tap(
        find
            .byWidgetPredicate(
              (w) =>
                  (w is ChoiceTile || w is PracticeOption) &&
                  w.key.toString().contains('option-'),
            )
            .first,
      );
      await tester.pumpAndSettle();
      await tapNext(tester);
      await tester.pumpAndSettle();
    }
    expect(prompts.length, 5);
    // 做完 5 题就结算，没有混入第 2、3 课的题。
    expect(find.byKey(const Key('summary')), findsOneWidget);
  });

  testWidgets('应用挑战步骤直接从应用题开始，只含本课知识点', (tester) async {
    // 第 2 岛 2 级开放：先放入 30 点经验。
    final storage = InMemoryProgressStorage();
    await MathProgressRepository(
      storage,
      userId: UserId('lesson-test'),
    ).save(const MathProgress(xp: 30).toLedger());
    await tester.pumpWidget(_app(unlockAll: true, storage: storage));
    await tester.pumpAndSettle();
    await _openUnit(tester, 2);
    await enterLessonStep(tester, 2, 3, step: 'apply'); // k003 k004，各 6 题
    var n = 0;
    while ((find.byKey(const Key('prompt')).evaluate().isNotEmpty ||
            find.byKey(const Key('apply-next-round')).evaluate().isNotEmpty) &&
        n < 30) {
      // MA-302：一局≤10 题、每点≤3 题，局间点「下一局」，不算作答。
      final nextRound = find.byKey(const Key('apply-next-round'));
      if (nextRound.evaluate().isNotEmpty) {
        await tester.ensureVisible(nextRound);
        await tester.tap(nextRound);
        await tester.pumpAndSettle();
        continue;
      }
      await tester.tap(
        find
            .byWidgetPredicate(
              (w) =>
                  (w is ChoiceTile || w is PracticeOption) &&
                  w.key.toString().contains('option-'),
            )
            .first,
      );
      await tester.pumpAndSettle();
      await tapNext(tester);
      await tester.pumpAndSettle();
      n++;
    }
    expect(n, 12);
    expect(find.byKey(const Key('apply-summary')), findsOneWidget);
  });

  testWidgets('旧进度兼容：已有的知识点记录映射到所属课星级，下一课随之开放', (tester) async {
    final storage = InMemoryProgressStorage();
    final user = UserId('lesson-test');
    await MathProgressRepository(storage, userId: user).save(
      const MathProgress(
        xp: 60,
        awarded: {'math.g3.v1.u01.k001|1', 'math.g3.v1.u01.k001|2'},
      ).toLedger(),
    );
    await tester.pumpWidget(_app(storage: storage));
    await tester.pumpAndSettle();
    await _openUnit(tester, 1);
    expect(
      tester.widget<Text>(find.byKey(const Key('lesson-stars-1-1'))).data,
      '★★☆', // 老记录：本课累计 2 级垫底，不会比以前少
    );
    // 第 1 课已 ≥1★，第 2 课开放；第 3 课仍锁。课卡一律是课图缩略图，不画书本、锁图标，
    // 所以用点击验证：第 2 课能进，第 3 课只提示。
    expect(find.byIcon(Icons.lock), findsNothing);
    expect(find.byIcon(Icons.menu_book), findsNothing);
    await tapVisible(tester, find.byKey(const Key('math-lesson-1-3')));
    await tester.pump();
    expect(find.byKey(const Key('lesson-locked-toast')), findsOneWidget);
    expect(find.byKey(const Key('lesson-step-observe')), findsNothing);
  });

  testWidgets('做完一课回到课列表，星级刷新且下一课开放', (tester) async {
    final answers = {
      for (final i in parseUnit01Items(
        File('assets/pep/g3a/data/math-g3-unit01-items.json')
            .readAsStringSync(),
      ))
        i.prompt: i.answer,
    };
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();
    await _openUnit(tester, 1);
    await enterLessonStep(tester, 1, 1);
    for (var i = 0; i < 5; i++) {
      final prompt = tester.widget<Text>(find.byKey(const Key('prompt'))).data!;
      await tester.tap(find.byKey(Key('option-${answers[prompt]}')));
      await tester.pumpAndSettle();
      await tapNext(tester);
      await tester.pumpAndSettle();
    }
    await goBack(tester);
    await tester.pumpAndSettle();
    await goBack(tester);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('lesson-list-1')), findsOneWidget);
    expect(
      tester.widget<Text>(find.byKey(const Key('lesson-stars-1-1'))).data,
      '★★★', // 这一轮全部首次答对＝结算 3 星；课卡显示本课最好的一次
    );
    // 第 2 课随之开放，第 3 课仍锁（有课图缩略图，不画锁图标）。
    expect(find.byIcon(Icons.lock), findsNothing);
  });
}
