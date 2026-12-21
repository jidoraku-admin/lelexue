import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/progress_store.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/domain/knowledge_points.dart';
import 'package:lelexue_english/domain/learned_summary.dart';
import 'package:lelexue_english/domain/level_run.dart';
import 'package:lelexue_english/domain/progress.dart';
import 'package:lelexue_english/domain/unit.dart';
import 'package:lelexue_english/ui/level_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  SpeechPlayer.enabled = false;

  const points = [
    KnowledgePoint(id: 'k1', name: '打招呼', pattern: 'p1'),
    KnowledgePoint(id: 'k2', name: '问名字', pattern: 'p2'),
  ];
  Question q(String id, String? kp) => Question(
    id: id,
    prompt: id,
    options: const ['对', '错'],
    answer: 0,
    explanation: '第一项',
    knowledgePointId: kp,
  );

  test('只列首次答对的知识点，去重并保持顺序', () {
    final names = learnedPointNames([
      FirstAnswer(question: q('a', 'k1'), correct: true),
      FirstAnswer(question: q('b', 'k1'), correct: true),
      FirstAnswer(question: q('c', 'k2'), correct: false),
      FirstAnswer(question: q('d', null), correct: true),
    ], points);
    expect(names, ['打招呼']);
  });

  testWidgets('结算页显示「本次学会了」', (t) async {
    SharedPreferences.setMockInitialValues({});
    // 课内外框（LessonScaffold）顶部更高，用高屏保证「下一题」在视口内。
    t.view.physicalSize = const Size(800, 1200);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    final level = Level(
      id: 'l1',
      stage: Stage.word,
      title: '测试关',
      passRate: 0.8,
      questions: [q('a', 'k1'), q('b', 'k2')],
    );
    await t.pumpWidget(
      MaterialApp(
        home: LevelPage(
          level: level,
          progress: Progress(),
          store: const ProgressStore(unitCode: 'Unit 1'),
          knowledgePoints: points,
        ),
      ),
    );
    for (var i = 0; i < 2; i++) {
      await t.tap(find.byKey(const ValueKey('option-0')));
      await t.pump(const Duration(milliseconds: 300));
      await t.tap(find.byKey(const ValueKey('next')));
      await t.pump(const Duration(milliseconds: 300));
    }
    expect(find.text('本次学会了：打招呼、问名字'), findsOneWidget);
  });
}
