import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/progress_store.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/domain/progress.dart';
import 'package:lelexue_english/domain/unit.dart';
import 'package:lelexue_english/ui/level_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

/// EN-T-325：关卡页冒烟——390、1280 宽能打开、不空白，答完能到结算页。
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
  for (final width in [390.0, 1280.0]) {
    testWidgets('关卡页：${width.toInt()} 宽能打开、玩到结算页', (tester) async {
      tester.view.physicalSize = Size(width, 900);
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
      expect(tester.takeException(), isNull);
      expect(find.text('题 1'), findsOneWidget, reason: '整屏空白：没有题面');
      for (var i = 0; i < 3; i++) {
        await tester.tap(find.byKey(const ValueKey('option-0')));
        await tester.pump();
        await tester.tap(find.byKey(const ValueKey('next')));
        await tester.pump(const Duration(seconds: 2));
      }
      expect(tester.takeException(), isNull);
      expect(find.text('过关！'), findsOneWidget);
      // EN-T-400：统一结算页有乐乐、星级、下一步。
      expect(find.byType(Mascot), findsOneWidget);
      expect(find.byType(LxStars), findsOneWidget);
      expect(find.text('返回地图'), findsOneWidget);
    });
  }
}
