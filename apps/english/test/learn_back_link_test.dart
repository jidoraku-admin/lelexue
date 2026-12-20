import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/progress_store.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/domain/error_explanation.dart';
import 'package:lelexue_english/domain/knowledge_points.dart';
import 'package:lelexue_english/domain/learn_script.dart';
import 'package:lelexue_english/domain/progress.dart';
import 'package:lelexue_english/domain/unit.dart';
import 'package:lelexue_english/ui/error_explanation_card.dart';
import 'package:lelexue_english/ui/learn_flow_page.dart';
import 'package:lelexue_english/ui/level_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

// 答错讲解「回到学习」回链（EN-T-244，设计 §3）。
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  SpeechPlayer.enabled = false;

  final ee = ErrorExplanation(
    kind: ErrorKind.other,
    rule: '规则',
    correctUsage: '用法',
    whyWrong: '原因',
  );

  testWidgets('讲解卡：给回调才显示「回到学习」，点击触发', (t) async {
    var n = 0;
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ErrorExplanationCard(explanation: ee, onBackToLearn: () => n++),
        ),
      ),
    );
    await t.tap(find.byKey(const Key('ee-back-to-learn')));
    expect(n, 1);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(body: ErrorExplanationCard(explanation: ee)),
      ),
    );
    expect(find.byKey(const Key('ee-back-to-learn')), findsNothing);
  });

  testWidgets('关卡页答错：显示「回到学习」并带回本关阶段', (t) async {
    SharedPreferences.setMockInitialValues({});
    Stage? got;
    await t.pumpWidget(
      MaterialApp(
        home: LevelPage(
          level: const Level(
            id: 'l1',
            stage: Stage.word,
            title: '测试关',
            passRate: 0.8,
            questions: [
              Question(
                id: 'q1',
                prompt: '题 1',
                options: ['对', '错'],
                answer: 0,
                explanation: '第一项',
              ),
            ],
          ),
          progress: Progress(),
          store: const ProgressStore(unitCode: 'Unit 1'),
          knowledgePoints: const [
            KnowledgePoint(id: 'k001', name: '打招呼', pattern: 'Hello! / Hi!'),
          ],
          onBackToLearn: (s) => got = s,
        ),
      ),
    );
    await t.tap(find.byKey(const ValueKey('option-1')));
    await t.pump(const Duration(milliseconds: 300));
    await t.ensureVisible(find.byKey(const Key('ee-back-to-learn')));
    await t.tap(find.byKey(const Key('ee-back-to-learn')));
    expect(got, Stage.word);
  });

  testWidgets('练习页顶部「先去学」：给回调才显示，点击触发', (t) async {
    SharedPreferences.setMockInitialValues({});
    var n = 0;
    Widget page({VoidCallback? go}) => MaterialApp(
      home: LevelPage(
        level: const Level(
          id: 'l1',
          stage: Stage.word,
          title: '测试关',
          passRate: 0.8,
          questions: [
            Question(
              id: 'q1',
              prompt: '题 1',
              options: ['对', '错'],
              answer: 0,
              explanation: '第一项',
            ),
          ],
        ),
        progress: Progress(),
        store: const ProgressStore(unitCode: 'Unit 1'),
        onGoLearn: go,
      ),
    );
    await t.pumpWidget(page());
    expect(find.byKey(const ValueKey('go-learn')), findsNothing);
    await t.pumpWidget(page(go: () => n++));
    await t.tap(find.byKey(const ValueKey('go-learn')));
    expect(n, 1);
  });

  testWidgets('学习关可从指定屏开始', (t) async {
    const script = LessonScript(
      lessonId: 'u1-l1',
      screens: [
        LearnScreen(type: LearnScreenType.scene, text: '情景屏'),
        LearnScreen(type: LearnScreenType.vocab, text: '单词屏'),
      ],
      keyPoints: ['要点一'],
    );
    await t.pumpWidget(
      const MaterialApp(home: LearnFlowPage(script: script, initialScreen: 1)),
    );
    expect(find.textContaining('单词屏'), findsWidgets);
    expect(find.textContaining('情景屏'), findsNothing);
  });
}
