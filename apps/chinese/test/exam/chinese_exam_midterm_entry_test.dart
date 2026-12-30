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
  // 入口先异步取回进度、读目录，等单元页出来（有可滚动的列表）再找按钮。
  for (var i = 0; i < 200 && find.byType(Scrollable).evaluate().isEmpty; i++) {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 50));
  }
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
  testWidgets('期中考试→入口页，范围是前四个单元', (t) async {
    await _open(t, const ValueKey('open-midterm-exam'));
    expect(find.byKey(const Key('exam-start')), findsOneWidget);
    expect(find.textContaining('共 4 个单元'), findsOneWidget);
  });
}
