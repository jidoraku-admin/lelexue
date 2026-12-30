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
  testWidgets('单元测试走完整场：开始→作答→交卷→看到分数、逐题讲解入口', timeout: timeout, (t) async {
    SharedPreferences.setMockInitialValues({});
    _big(t);
    await t.pumpWidget(const MaterialApp(home: LessonListPage(assetPath: 'assets/data/pep/unit1.json')));
    await t.pumpAndSettle();
    await t.ensureVisible(find.byKey(const ValueKey<String>('open-unit-exam')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey<String>('open-unit-exam')));
    await _settle(t, find.byKey(const Key('exam-start')));
    await t.tap(find.byKey(const Key('exam-start')));
    await _settle(t, find.byKey(const Key('exam-option-0')));
    for (var i = 0; i < 200; i++) {
      await t.tap(find.byKey(const Key('exam-option-0')));
      await t.pump(const Duration(milliseconds: 100));
      final next = find.byKey(const Key('exam-next'));
      if (next.evaluate().isEmpty) break;
      await t.tap(next);
      await t.pump(const Duration(milliseconds: 300));
    }
    await t.tap(find.byKey(const Key('exam-submit')));
    await t.pump(const Duration(milliseconds: 300));
    await t.tap(find.byKey(const Key('exam-confirm-submit')));
    await _settle(t, find.byKey(const Key('exam-score')));
    expect(find.byKey(const Key('exam-score')), findsOneWidget);
    expect(find.byKey(const Key('exam-exit')), findsOneWidget);
  });
}
