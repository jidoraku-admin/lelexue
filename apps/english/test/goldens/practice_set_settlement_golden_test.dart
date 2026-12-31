import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/progress_store.dart';
import 'package:lelexue_english/domain/progress.dart';
import 'package:lelexue_english/domain/unit.dart';
import 'package:lelexue_english/ui/review_hub_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart' show Mascot;
import 'package:shared_preferences/shared_preferences.dart';

/// EN-T-400：复习练习结算页 golden（决定 0094）——390 宽点选答完全部题后截图，图里应见乐乐、星级、下一步按钮。
void main() {
  testWidgets('复习练习：点选答完到结算页并截图', (tester) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 900);
    SharedPreferences.setMockInitialValues({});
    final qs = [
      for (var i = 0; i < 2; i++)
        Question(
          id: 'q$i',
          prompt: 'Pick apple $i',
          options: const ['apple', 'pear'],
          answer: 0,
          explanation: 'apple 是苹果',
        ),
    ];
    await tester.pumpWidget(
      MaterialApp(
        home: PracticeSetPage(
          title: '补测',
          questions: qs,
          progress: Progress(),
          store: const ProgressStore(unitCode: 'Unit 1'),
          clearOnRight: true,
        ),
      ),
    );
    for (var i = 0; i < 2; i++) {
      await tester.tap(find.byKey(const Key('practice-option-0')));
      await tester.pump(const Duration(milliseconds: 300));
    }
    expect(find.byKey(const Key('practice-done')), findsOneWidget);
    expect(find.byType(Mascot), findsOneWidget);
    expect(find.byIcon(Icons.star_rounded), findsWidgets);
    expect(find.textContaining('一组'), findsOneWidget);
    expect(find.text('回到课'), findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/practice_set_settlement.png'),
    );
  });
}
