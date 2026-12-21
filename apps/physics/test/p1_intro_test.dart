import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/main.dart';

// 测试视口 800×2400，页面左右各留 16，外框与页面左右各留 16，刻度尺宽 736，1 cm = 73.6 px。
const double _pxPerCm = 73.6;

Finder _ruler() => find
    .descendant(
      of: find.byType(GestureDetector),
      matching: find.byType(CustomPaint),
    )
    .first;

Future<void> _tapRulerCm(WidgetTester tester, double cm) async {
  final topLeft = tester.getTopLeft(_ruler());
  await tester.tapAt(topLeft + Offset(cm * _pxPerCm, 45));
  await tester.pump();
}

void main() {
  testWidgets('首关开头显示灯灯引导，点「知道了」后收起', (tester) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const PhysicsFirstSliceApp());
    await tester.pumpAndSettle();
    expect(find.textContaining('帮我读出这根刻度尺上的长度'), findsOneWidget);

    await tester.tap(find.text('知道了'));
    await tester.pump();
    expect(find.textContaining('帮我读出这根刻度尺上的长度'), findsNothing);
    expect(find.textContaining('第 1 / 5 题'), findsOneWidget);
  });

  testWidgets('第一题答对给出首次成功反馈', (tester) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const PhysicsFirstSliceApp());
    await tester.pumpAndSettle();

    // 第 1 题：车身 1.00 cm → 3.45 cm，长 2.45 cm
    await _tapRulerCm(tester, 1.00);
    await _tapRulerCm(tester, 3.45);
    await tester.ensureVisible(find.text('确认'));
    await tester.tap(find.text('确认'));
    await tester.pump();
    expect(find.textContaining('第一次读对了'), findsOneWidget);
  });

  testWidgets('答错时灯灯追问分度值', (tester) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const PhysicsFirstSliceApp());
    await tester.pumpAndSettle();

    await _tapRulerCm(tester, 0.00);
    await _tapRulerCm(tester, 5.00);
    await tester.ensureVisible(find.text('确认'));
    await tester.tap(find.text('确认'));
    await tester.pump();
    expect(find.textContaining('这把尺子的分度值是多少'), findsOneWidget);
  });
}
