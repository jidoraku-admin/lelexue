import 'dart:io';

import 'package:flutter/services.dart' show CachingAssetBundle, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/domain/lesson_catalog.dart';
import 'package:lelexue_english/domain/lesson_play.dart';
import 'package:lelexue_english/domain/unit.dart';
import 'package:lelexue_english/ui/lesson_play_games.dart';
import 'package:lelexue_english/ui/lesson_practice_page.dart';
import 'package:material_ui/material_ui.dart';

// EN-T-716：Unit 1 第 1 课「练一练」——词卡拖拼拼完一整组后要出本关结算（星级），
// 不能直接又回到第 1 题；认读、听选同用词卡拖拼时只出一关。
LessonStep _step(LessonStepKind k) => LessonStep(
  kind: k,
  level: Level(
    id: 'lesson-1-${k.name}',
    stage: Stage.use,
    title: 'Lesson 1 ${k.name}',
    questions: const [],
    passRate: 0.6,
  ),
);

void main() {
  SpeechPlayer.enabled = false;
  setUp(() => (rootBundle as CachingAssetBundle).clear());

  test('第 1 课认读、听选同用词卡拖拼：合成一关，两个步骤的星都记', () {
    final src = File('assets/data/lesson_play.json').readAsStringSync();
    final lesson = Lesson(
      number: 1,
      steps: [
        for (final k in [
          LessonStepKind.word,
          LessonStepKind.listen,
          LessonStepKind.dialogue,
          LessonStepKind.quiz,
        ])
          _step(k),
      ],
    );
    final stages = practiceStagesOf(
      lesson,
      stepGames: parseLessonStepGames(src),
      stepGamesByLesson: parseLessonStepGamesByLesson(src),
      unavailable: const {},
    );
    expect(stages.map((s) => s.gameId), [
      'word_drag',
      'dialogue_play',
      'match_clear',
    ]);
    expect(stages.first.allSteps.map((s) => s.kind), [
      LessonStepKind.word,
      LessonStepKind.listen,
    ]);
  });

  testWidgets('词卡拖拼拼完一整组：出本关结算，不再回到第 1 题', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final saved = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: LessonPracticePage(
          assetPath: 'assets/data/pep/unit1.json',
          lesson: 1,
          stages: [
            PracticeStage(
              step: _step(LessonStepKind.word),
              gameId: 'word_drag',
              alsoSteps: [_step(LessonStepKind.listen)],
            ),
            PracticeStage(step: _step(LessonStepKind.quiz), gameId: 'next'),
          ],
          builders: {
            'word_drag': lessonEmbeddedBuilders['word_drag']!,
            'next': (p, n, f) => const Scaffold(body: Text('next-game')),
          },
          onStage: (s, o) async =>
              saved.add('${s.allSteps.length}:${o.firstTryCorrect}/${o.total}'),
        ),
      ),
    );
    final stageResult = find.byKey(const ValueKey('practice-stage-result-0'));
    for (var i = 0; i < 40 && find.byType(Text).evaluate().length < 2; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
    var guard = 0;
    while (stageResult.evaluate().isEmpty && guard++ < 60) {
      await tester.pump(const Duration(milliseconds: 2600));
      final m = find
          .byWidgetPredicate(
            (w) =>
                w.key is ValueKey<String> &&
                (w.key! as ValueKey<String>).value.startsWith('slot-box-'),
          )
          .evaluate()
          .length;
      for (var k = 0; k < m; k++) {
        final part = find.byKey(ValueKey('part-p$k'));
        if (part.evaluate().isNotEmpty) await tester.tap(part);
        await tester.pump();
      }
      await tester.pump(const Duration(milliseconds: 3600));
      expect(tester.takeException(), isNull);
    }
    expect(stageResult, findsOneWidget, reason: '拼完一整组要出本关结算');
    expect(find.byKey(const ValueKey('word-drag-build-area')), findsNothing);
    expect(saved.length, 1);
    expect(saved.single.startsWith('2:'), isTrue, reason: '两个步骤一起记');
    expect(find.text('再玩一次这一关'), findsOneWidget);
    await tester.tap(find.text('下一步'));
    await tester.pumpAndSettle();
    expect(find.text('next-game'), findsOneWidget);
  });
}
