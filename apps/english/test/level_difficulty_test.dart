import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/progress_store.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/domain/level_run.dart';
import 'package:lelexue_english/domain/progress.dart';
import 'package:lelexue_english/domain/unit.dart';
import 'package:lelexue_english/ui/level_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

// 难度升降接入作答链路（EN-T-211，WBS 10.1）。
Level level() => Level(
  id: 'l1',
  stage: Stage.sentence,
  title: '测试关',
  passRate: 0.5,
  questions: [
    for (var i = 1; i <= 4; i++)
      Question(
        id: 'q$i',
        prompt: '题 $i',
        options: const ['对', '错'],
        answer: 0,
        explanation: '第一项',
        knowledgePointId: 'kp1',
      ),
  ],
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  SpeechPlayer.enabled = false;

  test('LevelRun：同知识点连错 2 题难度降一级并要求附加讲解', () {
    final run = LevelRun(level());
    run.answer(1);
    expect(run.extraExplain, isFalse);
    run.answer(0);
    run.next();
    run.answer(1);
    expect(run.extraExplain, isTrue);
    expect(run.difficulty['kp1']!.difficulty, 2);
  });

  test('LevelRun：连错 2 题后下一题自动带提示，且不算用提示', () {
    final qs = [
      for (var i = 1; i <= 4; i++)
        Question(
          id: 'h$i',
          prompt: '题 $i',
          options: const ['对', '错'],
          answer: 0,
          explanation: '第一项',
          hint: '选第一个',
          knowledgePointId: 'kp1',
        ),
    ];
    final run = LevelRun(
      Level(
        id: 'h',
        stage: Stage.sentence,
        title: 'h',
        passRate: 0.5,
        questions: qs,
      ),
    );
    run.answer(1);
    run.answer(0);
    run.next();
    expect(run.assistedHint, isFalse);
    run.answer(1);
    expect(run.extraExplain, isTrue);
    run.answer(0);
    run.next();
    expect(run.assistedHint, isTrue);
    expect(run.hintUsedOnCurrent, isFalse);
    run.answer(0);
    run.next();
    expect(run.assistedHint, isFalse);
  });

  test('LevelRun：连对 3 题难度升一级', () {
    final run = LevelRun(level());
    for (var i = 0; i < 3; i++) {
      run.answer(0);
      run.next();
    }
    expect(run.difficulty['kp1']!.difficulty, 4);
  });

  testWidgets('页面：连错两题后显示附加讲解', (t) async {
    SharedPreferences.setMockInitialValues({});
    await t.pumpWidget(
      MaterialApp(
        home: LevelPage(
          level: level(),
          progress: Progress(),
          store: const ProgressStore(unitCode: 'Unit 1'),
        ),
      ),
    );
    await t.tap(find.byKey(const ValueKey('option-1')));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const ValueKey('difficulty-explain')), findsNothing);
    await t.tap(find.byKey(const ValueKey('option-0')));
    await t.pump(const Duration(milliseconds: 300));
    await t.tap(find.byKey(const ValueKey('next')));
    await t.pump(const Duration(milliseconds: 300));
    await t.tap(find.byKey(const ValueKey('option-1')));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const ValueKey('difficulty-explain')), findsOneWidget);
    await t.pump(const Duration(seconds: 2));
  });
}
