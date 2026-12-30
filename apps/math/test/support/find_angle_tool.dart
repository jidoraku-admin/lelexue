// 测试用：把找角页的活动角拖到当前任务要求的角（比直角小 / 正好是直角 / 比直角大）。
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> doFindAngleTool(WidgetTester t) async {
  final goal = find.byKey(const Key('find-angle-tool-goal'));
  if (goal.evaluate().isEmpty) return;
  final text = (t.widget(goal) as Text).data ?? '';
  if (text.startsWith('拼出来了')) return;
  final pad = find.byKey(const Key('find-angle-tool-pad'));
  await t.ensureVisible(pad);
  await t.pump();
  final origin = t.getTopLeft(pad);
  // 顶点在 (40, 画布高-12)（矮屏紧凑版画布矮一些）；从底边右侧按下，拖到目标方向。
  final v = Offset(40, t.getSize(pad).height - 12);
  final start = v + const Offset(90, 0);
  final Offset target;
  if (text.contains('正好是直角')) {
    target = v + const Offset(0, -60);
  } else if (text.contains('比直角大')) {
    target = v + const Offset(-30, -52);
  } else {
    target = v + const Offset(42, -42);
  }
  await t.dragFrom(origin + start, target - start);
  await t.pump();
}
