import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/progress_store.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/domain/progress.dart';
import 'package:lelexue_english/domain/unit.dart';
import 'package:lelexue_english/ui/level_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// EN-T-324：认读第 2 题（中文→英文、配图）题干卡片不得空白。
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  SpeechPlayer.enabled = false;

  testWidgets('配图题的题干卡片带文字兜底', (t) async {
    SharedPreferences.setMockInitialValues({});
    t.view.physicalSize = const Size(800, 1200);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    final level = Level(
      id: 'l1',
      stage: Stage.word,
      title: '认读',
      passRate: 0.5,
      questions: const [
        Question(
          id: 'a',
          prompt: 'hello',
          options: ['你好', '再见'],
          answer: 0,
          explanation: 'x',
        ),
        Question(
          id: 'b',
          prompt: '猫',
          options: ['cat', 'dog'],
          answer: 0,
          explanation: 'x',
          picture: 'cat',
        ),
      ],
    );
    await t.pumpWidget(
      MaterialApp(
        home: LevelPage(
          level: level,
          progress: Progress(),
          store: const ProgressStore(unitCode: 'Unit 1'),
          knowledgePoints: const [],
        ),
      ),
    );
    await t.tap(find.byKey(const ValueKey('option-0')));
    await t.pump(const Duration(milliseconds: 300));
    await t.tap(find.byKey(const ValueKey('next')));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('第 2 / 2 题'), findsOneWidget);
    expect(find.byKey(const ValueKey('question-prompt')), findsOneWidget);
    expect(find.text('猫'), findsOneWidget);
  });
}
