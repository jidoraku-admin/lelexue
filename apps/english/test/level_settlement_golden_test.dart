import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/progress_store.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/domain/progress.dart';
import 'package:lelexue_english/domain/unit.dart';
import 'package:lelexue_english/ui/level_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// EN-T-400：决定 0094 验收口径——主线关卡页结算页 golden（乐乐、星级、返回地图可见）。
Level _level() => Level(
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
      ),
  ],
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  SpeechPlayer.enabled = false;
  setUp(() => SharedPreferences.setMockInitialValues({}));
  testWidgets('主线关卡页过关后显示统一结算页（golden）', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: LevelPage(
          level: _level(),
          progress: Progress(),
          store: const ProgressStore(unitCode: 'unit1'),
          autoAdvanceDelay: null,
        ),
      ),
    );
    await tester.pump();
    for (var i = 0; i < 3; i++) {
      await tester.tap(find.byKey(const ValueKey('option-0')));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('next')));
      await tester.pump(const Duration(seconds: 2));
    }
    expect(find.byType(Mascot), findsOneWidget);
    expect(find.byType(LxStars), findsOneWidget);
    expect(find.text('返回地图'), findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/level_settlement.png'),
    );
  });
}
