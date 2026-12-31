import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/ui/lesson_list_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('课页所有「练」步骤按钮（含锁定态）都带文字，没有空胶囊', (tester) async {
    tester.view.physicalSize = const Size(800, 1800); // 单列课页，窗口高一点才建全步骤卡
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      const MaterialApp(
        home: LessonListPage(assetPath: 'assets/data/pep/unit1.json'),
      ),
    );
    await tester.pumpAndSettle();
    // 步骤按钮收进「更多玩法」（EN-T-455），先展开第 1 课。
    await tester.tap(find.byKey(const ValueKey<String>('lesson-1')));
    await tester.pumpAndSettle();
    final steps = find.byWidgetPredicate(
      (w) =>
          w.key is ValueKey<String> &&
          ((w.key! as ValueKey<String>).value.startsWith('step-') ||
              (w.key! as ValueKey<String>).value.startsWith('practice-')) &&
          !(w.key! as ValueKey<String>).value.startsWith('step-lock-'),
    );
    expect(steps, findsWidgets);
    for (final e in steps.evaluate()) {
      final txt = find.descendant(
        of: find.byWidget(e.widget),
        matching: find.byType(Text),
      );
      expect(txt, findsWidgets, reason: '${e.widget.key}');
    }
  });
}
