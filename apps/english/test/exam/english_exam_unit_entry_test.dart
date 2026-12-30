import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/ui/lesson_list_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void _big(WidgetTester t) {
  t.view.physicalSize = const Size(800, 3000);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
}

Future<void> _settle(WidgetTester t, [Finder? until]) async {
  final sw = Stopwatch()..start();
  while (sw.elapsed < const Duration(seconds: 100)) {
    if (until != null && until.evaluate().isNotEmpty) return;
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  const timeout = Timeout(Duration(minutes: 3));
  testWidgets('单元页「单元测试」→ 入口页（没学完只提示，仍可先试试）', timeout: timeout, (t) async {
    SharedPreferences.setMockInitialValues({});
    _big(t);
    await t.pumpWidget(const MaterialApp(home: LessonListPage(assetPath: 'assets/data/pep/unit1.json')));
    await t.pumpAndSettle();
    await t.ensureVisible(find.byKey(const ValueKey<String>('open-unit-exam')));
    await t.pumpAndSettle();
    await expectLater(find.byType(Scaffold).first, matchesGoldenFile('goldens/exam_lesson_list_entry.png'));
    await t.tap(find.byKey(const ValueKey<String>('open-unit-exam')));
    await _settle(t, find.byKey(const Key('exam-start')));
    expect(find.byKey(const Key('exam-start')), findsOneWidget);
    expect(find.byKey(const Key('exam-not-ready')), findsOneWidget);
    expect(find.byKey(const Key('exam-range')), findsOneWidget);
    await expectLater(find.byType(Scaffold).last, matchesGoldenFile('goldens/exam_intro_not_ready.png'));
  });
}
