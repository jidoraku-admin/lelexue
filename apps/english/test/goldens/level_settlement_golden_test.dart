import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/progress_store.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/domain/knowledge_points.dart';
import 'package:lelexue_english/domain/progress.dart';
import 'package:lelexue_english/domain/unit.dart';
import 'package:lelexue_english/ui/level_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart' show Mascot;
import 'package:shared_preferences/shared_preferences.dart';

/// EN-T-400：关卡结算页 golden（决定 0094）——390 宽答完全部题后截图，图里应见乐乐与「本次学会了」。
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  SpeechPlayer.enabled = false;

  testWidgets('关卡：点选答完到结算页并截图', (tester) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 900);
    SharedPreferences.setMockInitialValues({});
    final level = Level(
      id: 'l1',
      stage: Stage.sentence,
      title: '测试关',
      passRate: 0.5,
      questions: [
        for (var i = 1; i <= 2; i++)
          Question(
            id: 'q$i',
            prompt: '题 $i',
            options: const ['对', '错'],
            answer: 0,
            explanation: '第一项',
            knowledgePointId: 'kp$i',
          ),
      ],
    );
    await tester.pumpWidget(
      MaterialApp(
        home: LevelPage(
          level: level,
          progress: Progress(),
          store: const ProgressStore(unitCode: 'Unit 1'),
          knowledgePoints: const [
            KnowledgePoint(id: 'kp1', name: '打招呼', pattern: 'p1'),
            KnowledgePoint(id: 'kp2', name: '问名字', pattern: 'p2'),
          ],
        ),
      ),
    );
    for (var i = 0; i < 2; i++) {
      await tester.tap(find.byKey(const ValueKey('option-0')));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.byKey(const ValueKey('next')));
      await tester.pump(const Duration(milliseconds: 300));
    }
    await tester.pump(const Duration(seconds: 2));
    expect(find.byType(Mascot), findsOneWidget);
    expect(find.textContaining('本次学会了'), findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/level_settlement.png'),
    );
  });
}
