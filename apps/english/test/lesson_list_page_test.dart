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
    // 单元页只放课（共用 LessonCard）；入口做成课后的小 chip，没有「单元进度 0%」。
    expect(find.text('已完成 0 / 3 课'), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('unit-progress')), findsNothing);
    expect(
      find.byKey(const ValueKey<String>('open-unit-overview')),
      findsOneWidget,
    );
    expect(find.byType(ActionChip), findsWidgets);
    expect(find.byKey(const ValueKey<String>('next-1')), findsNothing);
    // 点开第 1 课进课页：一个主按钮（未学时是「学」）+ 学、练一练、玩、各步骤卡。
    await tester.tap(find.byKey(const ValueKey<String>('lesson-1')));
    await tester.pumpAndSettle();
    final next = tester.widget<LxButton>(
      find.byKey(const ValueKey<String>('next-1')),
    );
    expect(next.label, '下一步：学');
    expect(next.onPressed, isNotNull);
    expect(find.byKey(const ValueKey<String>('learn-1')), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('practice-1')), findsOneWidget);
    // 第 2 课的「练一练」未解锁，点不开（课卡压淡，无回调）。
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('lesson-2')));
    await tester.pumpAndSettle();
    final locked = tester.widget<LessonCard>(
      find.descendant(
        of: find.byKey(const ValueKey<String>('practice-2')),
        matching: find.byType(LessonCard),
      ),
    );
    expect(locked.onTap, isNull);
    expect(locked.locked, isTrue);
  });
}
