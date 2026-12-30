import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/progress_store.dart';
import 'package:lelexue_english/domain/progress.dart';
import 'package:lelexue_english/domain/unit.dart';
import 'package:lelexue_english/ui/level_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Boss 没过关时：结算页不写含糊的「差一点」，说清还差几题到通关线（星级只反映首次正确率）。
void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('Boss 4 题错 2 题：写「再答对 N 题就能通关」，不出现「差一点」', (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final level = Level(
      id: 'boss',
      stage: Stage.boss,
      title: '单元 Boss',
      passRate: 0.8,
      questions: [
        for (var i = 0; i < 4; i++)
          Question(
            id: 'q$i',
            prompt: '题 $i',
            options: const ['对', '错'],
            answer: 0,
            explanation: '讲解 $i',
          ),
      ],
    );
    await tester.pumpWidget(
      MaterialApp(
        home: LevelPage(
          level: level,
          progress: Progress(),
          store: const ProgressStore(unitCode: 'Unit 1'),
          autoAdvanceDelay: Duration.zero,
        ),
      ),
    );
    var guard = 0;
    var firstTry = true;
    while (find.byKey(const ValueKey('level-settlement')).evaluate().isEmpty &&
        guard++ < 40) {
      final wrong = guard <= 2 && firstTry;
      if (wrong) {
        await tester.tap(find.byKey(const ValueKey('option-1')));
        await tester.pump(const Duration(milliseconds: 300));
        firstTry = false;
      }
      await tester.tap(find.byKey(const ValueKey('option-0')));
      await tester.pump(const Duration(milliseconds: 900));
      firstTry = true;
    }
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('level-settlement')), findsOneWidget);
    expect(find.textContaining('差一点'), findsNothing);
    expect(find.textContaining('题就能通关'), findsOneWidget);
    // 没过关：不给星、不写「做得不错」；主按钮直接补一补，返回地图用白底。
    expect(find.byIcon(Icons.star_rounded), findsNothing);
    expect(find.textContaining('做得不错'), findsNothing);
    expect(
      find.byKey(const ValueKey('boss-start-remediation')),
      findsOneWidget,
    );
    expect(find.textContaining('先补这'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('boss-start-remediation')));
    await tester.pumpAndSettle();
    expect(find.textContaining('第 1 /'), findsOneWidget);
  });
}
