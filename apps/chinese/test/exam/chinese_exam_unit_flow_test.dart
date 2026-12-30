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

Future<void> _flow(WidgetTester t) async {
  await t.tap(find.byKey(const Key('exam-start')));
  for (var i = 0; i < 600 && find.byKey(const Key('exam-option-0')).evaluate().isEmpty; i++) {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 50));
  }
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
  for (var i = 0; i < 600 && find.byKey(const Key('exam-score')).evaluate().isEmpty; i++) {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('单元测试走完整场：开始→作答→交卷→看到分数', (t) async {
    await _open(t, const ValueKey('open-unit-exam'));
    await _flow(t);
    expect(find.byKey(const Key('exam-score')), findsOneWidget);
    expect(find.byKey(const Key('exam-exit')), findsOneWidget);
  });
}
