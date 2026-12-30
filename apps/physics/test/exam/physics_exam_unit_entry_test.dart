import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/entry.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/progress/progress_store.dart';

Widget _app(ProgressStorage s) => MaterialApp(
      home: buildSubjectEntry(
        userId: UserId('exam-entry-test'),
        subject: SubjectCode.physics,
        onExit: () {},
        storage: s,
        learnData: Future.value(const {}),
      ),
    );

Future<void> _open(WidgetTester t, Key key) async {
  t.view.physicalSize = const Size(800, 1400);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(_app(InMemoryProgressStorage()));
  await t.pumpAndSettle();
  await t.scrollUntilVisible(find.byKey(key), 400);
  await t.ensureVisible(find.byKey(key));
  await t.pumpAndSettle();
  await t.tap(find.byKey(key));
  for (var i = 0; i < 600 && find.byKey(const Key('exam-start')).evaluate().isEmpty; i++) {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  testWidgets('章页「单元测试」→ 入口页：没学完只提示，仍可先试试', (t) async {
    await _open(t, const Key('entry-unit-exam-1'));
    expect(find.byKey(const Key('exam-start')), findsOneWidget);
    expect(find.byKey(const Key('exam-not-ready')), findsOneWidget);
    expect(find.byKey(const Key('exam-range')), findsOneWidget);
  });
}
