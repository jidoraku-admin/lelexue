import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/data/unit_loader.dart';
import 'package:lelexue_chinese/entry.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/subject_code.dart';
import 'package:shared/core/user_id.dart';

import '../toc_fixture.dart';

Future<void> _open(WidgetTester t, Key key) async {
  t.view.physicalSize = const Size(900, 2400);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    MaterialApp(
      home: buildSubjectEntry(
        tocLoader: testTocLoader,
        userId: UserId('exam-entry'),
        subject: SubjectCode.chinese,
        onExit: () {},
        loader: () => loadUnitData(1),
      ),
    ),
  );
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
  TestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('单元页「单元测试」→ 入口页：没学完只提示，仍可先试试', (t) async {
    await _open(t, const ValueKey('open-unit-exam'));
    expect(find.byKey(const Key('exam-start')), findsOneWidget);
    expect(find.byKey(const Key('exam-not-ready')), findsOneWidget);
    expect(find.byKey(const Key('exam-range')), findsOneWidget);
  });
}
