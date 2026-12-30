import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/ui/lesson_list_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// EN-T-455：单元页（课卡）与课页（左图右步骤）golden（决定 0094）——390×844 与 1280×800 各一张。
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
    // 单元页：只放课卡，入口是课后的小 chip。
    expect(find.byKey(const ValueKey<String>('lesson-1')), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('next-1')), findsNothing);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('${c.name}.png'),
    );
    // 点开第 1 课：课页，一个主按钮 + 学、练一练等步骤卡，再截一张。
    await tester.tap(find.byKey(const ValueKey<String>('lesson-1')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey<String>('next-1')), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('practice-1')), findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('${c.name}_more.png'),
    );
  });
}
