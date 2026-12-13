import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/progress_store.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/domain/level_run.dart';
import 'package:lelexue_english/domain/progress.dart';
import 'package:lelexue_english/domain/unit.dart';
import 'package:lelexue_english/ui/level_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

// 提示规则接入作答链路（EN-T-211，WBS 10.2）。
Level level({String? hint = '看看主语是单数还是复数'}) => Level(
  id: 'l1',
  stage: Stage.sentence,
  title: '测试关',
  passRate: 0.5,
  questions: [
    for (var i = 1; i <= 5; i++)
      Question(
        id: 'q$i',
        prompt: '题 $i',
        options: const ['对', '错'],
        answer: 0,
        explanation: '第一项',
        knowledgePointId: 'kp1',
        hint: hint,
      ),
  ],
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  SpeechPlayer.enabled = false;

  test('没有提示的题目不能使用提示', () {
    final run = LevelRun(level(hint: null));
    expect(run.useHint(), isFalse);
    expect(run.hintUsedOnCurrent, isFalse);
  });

  test('全部用提示答对：仍通过（1★），但不能到 2★、3★', () {
    final run = LevelRun(level());
    for (var i = 0; i < 5; i++) {
      expect(run.useHint(), isTrue);
      expect(run.useHint(), isFalse);
      run.answer(0);
      run.next();
    }
    expect(run.passed, isTrue);
    expect(run.stars, 1);
  });

  test('不用提示全对：3★', () {
    final run = LevelRun(level());
    for (var i = 0; i < 5; i++) {
      run.answer(0);
      run.next();
    }
    expect(run.stars, 3);
  });

  testWidgets('页面：点提示后显示提示文字，下一题重置', (t) async {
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
    expect(find.byKey(const ValueKey('hint-text')), findsNothing);
    await t.tap(find.byKey(const ValueKey('use-hint')));
    await t.pump();
    expect(find.byKey(const ValueKey('hint-text')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('option-0')));
    await t.pump(const Duration(milliseconds: 300));
    await t.tap(find.byKey(const ValueKey('next')));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const ValueKey('hint-text')), findsNothing);
    expect(find.byKey(const ValueKey('use-hint')), findsOneWidget);
    await t.pump(const Duration(seconds: 2));
  });
}
