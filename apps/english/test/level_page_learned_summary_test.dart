import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/progress_store.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/domain/knowledge_points.dart';
import 'package:lelexue_english/domain/progress.dart';
import 'package:lelexue_english/domain/unit.dart';
import 'package:lelexue_english/ui/level_page.dart';
import 'package:shared/widgets/widgets.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

// 「本次学会了」小结（EN-T-244 部分）：结算页列出首次答对的知识点。
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  SpeechPlayer.enabled = false;

  final level = Level(
    id: 'l1',
    stage: Stage.sentence,
    title: '测试关',
    passRate: 0.5,
    questions: [
      for (var i = 1; i <= 3; i++)
        Question(
          id: 'q$i',
          prompt: '题 $i',
          options: const ['对', '错'],
          answer: 0,
          explanation: '第一项',
          knowledgePointId: i == 3 ? 'kp2' : 'kp1',
        ),
    ],
  );
  const points = [
    KnowledgePoint(id: 'kp1', name: '打招呼', pattern: 'p1'),
    KnowledgePoint(id: 'kp2', name: '问名字', pattern: 'p2'),
  ];

  Future<void> choose(WidgetTester t, int i) async {
    await t.tap(find.byKey(ValueKey('option-$i')));
    await t.pump(const Duration(milliseconds: 300));
  }

  Future<void> next(WidgetTester t) async {
    await t.tap(find.byKey(const ValueKey('next')));
    await t.pump(const Duration(milliseconds: 300));
  }

  testWidgets('结算页列出首次答对的知识点，答错的不列', (t) async {
    SharedPreferences.setMockInitialValues({});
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
    await choose(t, 0);
    await next(t);
    await choose(t, 0);
    await next(t);
    await choose(t, 1); // 首次答错
    await choose(t, 0);
    await next(t);
    // 组末再来一次：答错的题再出现一次。
    expect(find.textContaining('再来一次'), findsOneWidget);
    await choose(t, 0);
    await next(t);
    expect(find.text('本次学会了：打招呼'), findsOneWidget);
    // EN-T-400：结算页有乐乐，并可点开看知识点讲解（用已有 pattern）。
    expect(find.byType(Mascot), findsOneWidget);
    expect(find.byType(SettlementLearnedList), findsOneWidget);
    await t.pump(const Duration(seconds: 1));
  });
}
