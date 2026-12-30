import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/progress_store.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/domain/progress.dart';
import 'package:lelexue_english/domain/unit.dart';
import 'package:lelexue_english/ui/level_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/lx_ui.dart';

Level _level(Stage s) => Level(
  id: 'p',
  stage: s,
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
        knowledgePointId: 'kp1',
      ),
  ],
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  SpeechPlayer.enabled = false;

  // 「闯」定义：认词关归练（第 2 段）；Boss、复习关、补救关归闯（第 3 段）。
  for (final c in [
    (Stage.word, 1),
    (Stage.boss, 2),
    (Stage.review, 2),
    (Stage.remediation, 2),
  ]) {
    testWidgets('${c.$1.name} 页眉在第 ${c.$2 + 1} 段', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: LevelPage(
            level: _level(c.$1),
            progress: Progress(),
            store: const ProgressStore(unitCode: 'Unit 1'),
          ),
        ),
      );
      final s = tester.widget<LessonScaffold>(find.byType(LessonScaffold));
      expect(s.phase, c.$2);
    });
  }
}
