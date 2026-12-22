import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/ui/lesson_list_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// EN-T-323：单元页顶部按钮放到标题下一行，窄屏标题完整可见、按钮触控不低于 48。
void main() {
  testWidgets('390 与 1280 宽：标题完整，按钮在标题下方且不低于 48', (tester) async {
    SharedPreferences.setMockInitialValues({});
    addTearDown(tester.view.reset);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 800);
    await tester.pumpWidget(
      const MaterialApp(
        home: LessonListPage(assetPath: 'assets/data/pep/unit1.json'),
      ),
    );
    await tester.pumpAndSettle();
    final title = find.text('Unit 1 Making friends');
    expect(title, findsOneWidget);
    for (final w in [390.0, 1280.0]) {
      tester.view.physicalSize = Size(w, 800);
      await tester.pumpAndSettle();
      final t = tester.getRect(title);
      expect(t.width, greaterThan(w / 3), reason: '$w 宽标题未被挤压');
      expect(t.right, lessThanOrEqualTo(w));
      for (final k in ['open-unit-overview', 'open-knowledge-album']) {
        final f = find.byKey(ValueKey<String>(k));
        if (f.evaluate().isEmpty) continue;
        final r = tester.getRect(f);
        expect(r.height, greaterThanOrEqualTo(48), reason: k);
        expect(r.top, greaterThanOrEqualTo(t.bottom), reason: '$k 在标题下方');
        expect(r.right, lessThanOrEqualTo(w), reason: '$k 不溢出');
      }
    }
  });
}
