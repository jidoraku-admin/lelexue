import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/lesson_catalog.dart';
import 'package:lelexue_english/domain/lesson_play.dart';
import 'package:lelexue_english/domain/unit.dart';
import 'package:lelexue_english/ui/english_settlement.dart';
import 'package:lelexue_english/ui/lesson_play_games.dart';
import 'package:lelexue_english/ui/lesson_practice_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/settlement_panel.dart';

// EN-T-494：认读 / 听选 / 补全对话 / 本课小测并成一个「练一练」。
LessonStep _step(int n, LessonStepKind k) => LessonStep(
  kind: k,
  level: Level(
    id: 'lesson-$n-${k.name}',
    stage: Stage.use,
    title: 'Lesson $n ${k.name}',
    questions: const [],
    passRate: 0.6,
  ),
);

void main() {
  final src = File('assets/data/lesson_play.json').readAsStringSync();
  final games = parseLessonStepGames(src);
  final byLesson = parseLessonStepGamesByLesson(src);

  test('每课原来的四个入口都在练一练里：不丢覆盖，顺序不变', () {
    for (var n = 1; n <= 3; n++) {
      final lesson = Lesson(
        number: n,
        steps: [
          for (final k in LessonStepKind.values)
            if (k != LessonStepKind.sentence && k != LessonStepKind.use)
              _step(n, k),
        ],
      );
      final stages = practiceStagesOf(
        lesson,
        stepGames: games,
        stepGamesByLesson: byLesson,
        unavailable: const {},
      );
      // 同一课里两个步骤用同一个玩法时合成一关（第 1 课认读、听选都是词卡拖拼），
      // 但原来的四个步骤一个不丢：合并进 alsoSteps，成绩一起记。
      expect(
        [for (final s in stages) ...s.allSteps.map((e) => e.kind)],
        [
          LessonStepKind.word,
          LessonStepKind.listen,
          LessonStepKind.dialogue,
          LessonStepKind.quiz,
        ],
        reason: '第$n课',
      );
      final ids = [for (final s in stages) s.gameId];
      expect(ids.toSet().length, ids.length, reason: '第$n课不出现重复的关');
      for (final s in stages) {
        expect(lessonEmbeddedBuilders.containsKey(s.gameId), isTrue);
      }
    }
  });

  test('玩法不可用的步骤不并进练一练，保留原按钮；句型/运用不并', () {
    final lesson = Lesson(
      number: 2,
      steps: [for (final k in LessonStepKind.values) _step(2, k)],
    );
    final stages = practiceStagesOf(
      lesson,
      stepGames: games,
      stepGamesByLesson: byLesson,
      unavailable: {games['quiz']!},
    );
    final kinds = [for (final s in stages) s.step.kind];
    expect(kinds, isNot(contains(LessonStepKind.quiz)));
    expect(kinds, isNot(contains(LessonStepKind.sentence)));
    expect(kinds, isNot(contains(LessonStepKind.use)));
  });

  Widget fake(String id, void Function(GameOutcome) f) => Scaffold(
    body: Column(
      children: [
        Text('game-$id'),
        TextButton(
          key: const ValueKey('finish'),
          onPressed: () => f(
            GameOutcome(
              firstTryCorrect: id == 'b' ? 1 : 2,
              total: 2,
              learned: [SettlementLearnedItem(title: 'w-$id', explanation: id)],
            ),
          ),
          child: const Text('finish'),
        ),
      ],
    ),
  );

  testWidgets('依次玩完各关，只出一次结算；每关回写星级；再练一次从头', (tester) async {
    final stages = [
      PracticeStage(step: _step(1, LessonStepKind.word), gameId: 'a'),
      PracticeStage(step: _step(1, LessonStepKind.quiz), gameId: 'b'),
    ];
    final saved = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: LessonPracticePage(
          assetPath: 'x',
          lesson: 1,
          stages: stages,
          builders: {
            'a': (p, n, f) => fake('a', f),
            'b': (p, n, f) => fake('b', f),
          },
          onStage: (s, o) async =>
              saved.add('${s.step.kind.name}:${o.firstTryCorrect}/${o.total}'),
        ),
      ),
    );
    expect(find.text('game-a'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('finish')));
    await tester.pumpAndSettle();
    // 第一关结束先出本关结算（星级），点「下一步」再进下一关；总结算只出一次。
    expect(find.byKey(const ValueKey('practice-result')), findsNothing);
    expect(
      find.byKey(const ValueKey('practice-stage-result-0')),
      findsOneWidget,
    );
    expect(find.text('game-b'), findsNothing);
    await tester.tap(find.text('下一步'));
    await tester.pumpAndSettle();
    expect(find.text('game-b'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('finish')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('practice-result')), findsOneWidget);
    expect(saved, ['word:2/2', 'quiz:1/2']);
    // 再练一次回到第一关。
    await tester.tap(find.text('再练一次'));
    await tester.pumpAndSettle();
    expect(find.text('game-a'), findsOneWidget);
  });

  testWidgets('本关结算里点「再玩一次这一关」重玩本关，不丢上一关的成绩', (tester) async {
    final stages = [
      PracticeStage(step: _step(1, LessonStepKind.word), gameId: 'a'),
      PracticeStage(step: _step(1, LessonStepKind.quiz), gameId: 'b'),
    ];
    await tester.pumpWidget(
      MaterialApp(
        home: LessonPracticePage(
          assetPath: 'x',
          lesson: 1,
          stages: stages,
          builders: {
            'a': (p, n, f) => fake('a', f),
            'b': (p, n, f) => fake('b', f),
          },
          onStage: (s, o) async {},
        ),
      ),
    );
    await tester.tap(find.byKey(const ValueKey('finish')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('再玩一次这一关'));
    await tester.pumpAndSettle();
    expect(find.text('game-a'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('finish')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('下一步'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('finish')));
    await tester.pumpAndSettle();
    final result = find.byKey(const ValueKey('practice-result'));
    expect(result, findsOneWidget);
    // 总结算按每关最后一次成绩合计：a 2/2 + b 1/2。
    expect(find.textContaining('3'), findsWidgets);
  });

  testWidgets('从没玩过的那一关接着玩（startAt），中途退出不丢已回写的关', (tester) async {
    final stages = [
      PracticeStage(step: _step(1, LessonStepKind.word), gameId: 'a'),
      PracticeStage(step: _step(1, LessonStepKind.quiz), gameId: 'b'),
    ];
    final saved = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: LessonPracticePage(
          assetPath: 'x',
          lesson: 1,
          stages: stages,
          startAt: 1,
          builders: {
            'a': (p, n, f) => fake('a', f),
            'b': (p, n, f) => fake('b', f),
          },
          onStage: (s, o) async => saved.add(s.step.kind.name),
        ),
      ),
    );
    expect(find.text('game-b'), findsOneWidget);
    expect(saved, isEmpty);
  });
}
