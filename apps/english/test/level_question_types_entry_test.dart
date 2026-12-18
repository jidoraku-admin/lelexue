import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/progress_store.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/domain/progress.dart';
import 'package:lelexue_english/domain/unit.dart';
import 'package:lelexue_english/ui/level_page.dart';
import 'package:lelexue_english/ui/question_type_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

// 25.3：过关结算页的「题型加练」入口（有单元题库路径才出现，且只在过关时出现）。
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  SpeechPlayer.enabled = false;

  final level = Level(
    id: 'l1',
    stage: Stage.word,
    title: '测试关',
    passRate: 0.8,
    questions: [
      Question(
        id: 'q1',
        prompt: '题',
        options: const ['对', '错'],
        answer: 0,
        explanation: '讲解',
      ),
    ],
  );

  // pick 为首次作答的选项：0 答对（过关），1 答错（未过关）。
  Future<void> play(WidgetTester t, String? path, int pick) async {
    SharedPreferences.setMockInitialValues({});
    await t.pumpWidget(
      MaterialApp(
        home: LevelPage(
          level: level,
          progress: Progress(),
          store: const ProgressStore(unitCode: 'Unit 1'),
          unitAssetPath: path,
        ),
      ),
    );
    await t.tap(find.byKey(ValueKey('option-$pick')));
    await t.pump(const Duration(milliseconds: 300));
    if (pick != 0) {
      await t.tap(find.byKey(const ValueKey('option-0')));
      await t.pump(const Duration(milliseconds: 300));
    }
    await t.tap(find.byKey(const ValueKey('next')));
    await t.pump(const Duration(milliseconds: 300));
  }

  testWidgets('过关且有题库路径：出现题型加练并可进入', (t) async {
    await play(t, 'assets/data/pep/unit1.json', 0);
    final b = find.byKey(const Key('level-question-types'));
    expect(b, findsOneWidget);
    await t.ensureVisible(b);
    await t.tap(b);
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(find.byType(QuestionTypePage), findsOneWidget);
  });

  testWidgets('没给路径：不出现入口', (t) async {
    await play(t, null, 0);
    expect(find.byKey(const Key('level-question-types')), findsNothing);
  });

  testWidgets('未过关：不出现入口', (t) async {
    await play(t, 'assets/data/pep/unit1.json', 1);
    expect(find.text('过关！'), findsNothing);
    expect(find.byKey(const Key('level-question-types')), findsNothing);
  });
}
