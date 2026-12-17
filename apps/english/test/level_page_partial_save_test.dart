import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/progress_store.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/domain/progress.dart';
import 'package:lelexue_english/domain/unit.dart';
import 'package:lelexue_english/ui/level_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

// EN-T-244：练习随时可停，中途退出已答的错题不丢，且不记星级。
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  SpeechPlayer.enabled = false;

  testWidgets('中途退出保存错题，不记星级', (t) async {
    SharedPreferences.setMockInitialValues({});
    final progress = Progress();
    final level = Level(
      id: 'l1',
      stage: Stage.use,
      title: '测试关',
      passRate: 0.8,
      questions: [
        for (var i = 1; i <= 3; i++)
          Question(
            id: 'q$i',
            prompt: '题 $i',
            options: const ['对', '错'],
            answer: 0,
            explanation: '第一项',
          ),
      ],
    );
    await t.pumpWidget(
      MaterialApp(
        home: LevelPage(
          level: level,
          progress: progress,
          store: const ProgressStore(unitCode: 'Unit 1'),
        ),
      ),
    );
    await t.tap(find.text('错').first);
    await t.pump();
    await t.pumpWidget(const MaterialApp(home: SizedBox()));
    expect(progress.missed, contains('q1'));
    expect(progress.stars.containsKey('l1'), isFalse);
  });
}
