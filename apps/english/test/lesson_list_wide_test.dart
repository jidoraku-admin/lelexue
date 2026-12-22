import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/ui/lesson_list_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('EN-T-323：1280 宽标题完整、顶部按钮触控不低于 48', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(
        home: LessonListPage(assetPath: 'assets/data/pep/unit1.json'),
      ),
    );
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.pumpAndSettle();
    final bar = tester.widget<AppBar>(find.byType(AppBar));
    final text = (bar.title! as Text).data!;
    expect(text, isNotEmpty);
    expect(text.contains('…'), isFalse);
    final title = find.text(text);
    expect(title, findsOneWidget);
    expect(tester.getSize(title).width, greaterThan(150));
    for (final k in ['open-knowledge-album', 'open-unit-overview']) {
      final f = find.byKey(ValueKey<String>(k));
      if (f.evaluate().isEmpty) continue;
      expect(tester.getSize(f).height, greaterThanOrEqualTo(48));
    }
  });
}
