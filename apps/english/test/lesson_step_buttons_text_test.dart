import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/ui/lesson_list_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('课页所有「练」步骤按钮（含锁定态）都带文字，没有空胶囊', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      const MaterialApp(
        home: LessonListPage(assetPath: 'assets/data/pep/unit1.json'),
      ),
    );
    await tester.pumpAndSettle();
    // 步骤按钮收进「更多玩法」（EN-T-455），先展开第 1 课。
    tester
        .widget<LxButton>(find.byKey(const ValueKey<String>('more-1')))
        .onPressed!();
    await tester.pumpAndSettle();
    final steps = find.byWidgetPredicate(
      (w) =>
          w.key is ValueKey<String> &&
          ((w.key! as ValueKey<String>).value.startsWith('step-') ||
              (w.key! as ValueKey<String>).value.startsWith('practice-')) &&
          !(w.key! as ValueKey<String>).value.startsWith('step-lock-'),
    );
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -400));
    await tester.pumpAndSettle();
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
