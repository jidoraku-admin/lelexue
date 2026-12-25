import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/ui/lesson_list_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// EN-T-455：课页「一个主按钮 + 更多玩法」golden（决定 0094）——390×844 与 1280×800 各一张。
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const c = (name: 'lesson_next_1280', w: 1280.0, h: 800.0);

  testWidgets('课页：${c.name} 主按钮与更多玩法', (tester) async {
    addTearDown(tester.view.reset);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = Size(c.w, c.h);
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      const MaterialApp(
        home: LessonListPage(assetPath: 'assets/data/pep/unit1.json'),
      ),
    );
    await tester.pumpAndSettle();
    // 收起时：只有一个主按钮。
    expect(find.byKey(const ValueKey<String>('next-1')), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('step-1-word')), findsNothing);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('${c.name}.png'),
    );
    // 点开「更多玩法」：仍可单独玩，并再截一张。
    tester
        .widget<LxButton>(find.byKey(const ValueKey<String>('more-1')))
        .onPressed!();
    await tester.pumpAndSettle();
    final open = tester.widget<LxButton>(
      find.byKey(const ValueKey<String>('step-1-word')),
    );
    expect(open.onPressed, isNotNull);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('${c.name}_more.png'),
    );
  });
}
