import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/ui/lesson_list_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('单元 → 课：列出 Lesson 1～3 与步骤按钮，后续步骤锁定', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(800, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(
        home: LessonListPage(assetPath: 'assets/data/pep/unit1.json'),
      ),
    );
    await tester.pumpAndSettle();
    for (var n = 1; n <= 3; n++) {
      expect(find.byKey(ValueKey<String>('lesson-$n')), findsOneWidget);
    }
    expect(find.text('Lesson 1'), findsOneWidget);
    // EN-T-455：每课一个主按钮（未学时是「学」），其余收进「更多玩法」，点开才有。
    final next = tester.widget<LxButton>(
      find.byKey(const ValueKey<String>('next-1')),
    );
    expect(next.label, '下一步：学');
    expect(next.onPressed, isNotNull);
    expect(find.byKey(const ValueKey<String>('learn-1')), findsNothing);
    expect(find.byKey(const ValueKey<String>('step-1-word')), findsNothing);
    for (final n in [1, 2]) {
      final more = find.byKey(ValueKey<String>('more-$n'));
      tester.widget<LxButton>(more).onPressed!();
      await tester.pumpAndSettle();
    }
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
    // 再点一次收起。
    tester
        .widget<LxButton>(find.byKey(const ValueKey<String>('more-1')))
        .onPressed!();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey<String>('step-1-word')), findsNothing);
  });
}
