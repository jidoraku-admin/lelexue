import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/ui/unit_list_page.dart';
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
  testWidgets('册首页有期中、期末入口，点进考试入口页', timeout: timeout, (t) async {
    SharedPreferences.setMockInitialValues({'english.firstExperience.done.v1': true});
    _big(t);
    await t.pumpWidget(const MaterialApp(home: UnitListPage()));
    await _settle(t);
    expect(find.byKey(const ValueKey<String>('open-final-exam')), findsOneWidget);
    await expectLater(find.byType(Scaffold).first, matchesGoldenFile('goldens/exam_unit_list_entries.png'));
    await t.ensureVisible(find.byKey(const ValueKey<String>('open-midterm-exam')));
    await t.tap(find.byKey(const ValueKey<String>('open-midterm-exam')));
    await _settle(t, find.byKey(const Key('exam-start')));
    expect(find.byKey(const Key('exam-start')), findsOneWidget);
    expect(find.textContaining('期中考试'), findsWidgets);
    await expectLater(find.byType(Scaffold).last, matchesGoldenFile('goldens/exam_intro_midterm.png'));
  });
}
