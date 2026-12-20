// 返回上一页：v2 课内外框用 ✕（lesson-close），其余页面仍用返回箭头。
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> goBack(WidgetTester tester) async {
  final close = find.byKey(const Key('lesson-close'));
  if (close.evaluate().isNotEmpty) {
    await tester.tap(close);
    await tester.pumpAndSettle();
  } else {
    await tester.pageBack();
  }
}

/// 点「下一题」：v2 外框下按钮可能在屏外，先滚到可见再点。
Future<void> tapNext(WidgetTester tester) async {
  await tester.ensureVisible(find.text('下一题'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('下一题'));
}
