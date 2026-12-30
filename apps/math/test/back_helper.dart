// 返回上一页：v2 课内外框用 ✕（lesson-close），其余页面仍用返回箭头。
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> goBack(WidgetTester tester) async {
  final close = find.byKey(const Key('lesson-close'));
  if (close.evaluate().isNotEmpty) {
    await tester.tap(close);
    await tester.pumpAndSettle();
  } else if (find.byTooltip('返回').evaluate().isNotEmpty) {
    // 页间返回的提示是「返回」（不留英文 Back）；flutter_test 的 pageBack 只认 Back。
    await tester.tap(find.byTooltip('返回'));
    await tester.pumpAndSettle();
  } else {
    await tester.pageBack();
  }
}

/// 点「下一题」：v2 外框下按钮可能在屏外，先滚到可见再点。
Future<void> tapNext(WidgetTester tester) async {
  // MA-185 ⑥：答错时只有讲解卡的「我知道了」，答对才有「下一题」。
  final next = find.text('下一题').evaluate().isNotEmpty
      ? find.text('下一题')
      : find.text('我知道了');
  await tester.ensureVisible(next);
  await tester.pumpAndSettle();
  await tester.tap(next);
}
