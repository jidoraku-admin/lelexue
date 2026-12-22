import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/ui/lesson_list_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('单元 → 课：列出 Lesson 1～3 与步骤按钮，后续步骤锁定', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      const MaterialApp(
        home: LessonListPage(assetPath: 'assets/data/pep/unit1.json'),
      ),
    );
    await tester.pumpAndSettle();
    for (var n = 1; n <= 3; n++) {
      final card = find.byKey(ValueKey<String>('lesson-$n'));
      await tester.scrollUntilVisible(card, 200);
      expect(card, findsOneWidget);
    }
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey<String>('lesson-1')),
      -200,
    );
    expect(find.text('Lesson 1'), findsOneWidget);
    final locked = tester.widget<LxButton>(
      find.byKey(const ValueKey<String>('step-2-listen')),
    );
    expect(locked.onPressed, isNull);
    expect(locked.label.contains('🔒'), isFalse);
    expect(
      find.byKey(const ValueKey<String>('step-lock-2-listen')),
      findsOneWidget,
    );
    final open = tester.widget<LxButton>(
      find.byKey(const ValueKey<String>('step-1-word')),
    );
    expect(open.onPressed, isNotNull);
    expect(
      find.byKey(const ValueKey<String>('open-unit-overview')),
      findsOneWidget,
    );
  });
}
