// S-78-a：小屏结算页不挤坏（360×640、390×844，含 1.3 倍字体与外层固定底栏）。
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/lx_ui.dart';
import 'package:shared/widgets/settlement_panel.dart';

void main() {
  final learned = [
    for (var i = 0; i < 4; i++)
      SettlementLearnedItem(title: '知识点$i', explanation: '讲解$i'),
  ];
  for (final (w, h, ts) in [
    (360.0, 640.0, 1.0),
    (360.0, 640.0, 1.3),
    (390.0, 844.0, 1.0),
  ]) {
    testWidgets('小屏 $w x $h 字体 $ts：有星、有列表、可滚动、可点开', (tester) async {
      tester.view.physicalSize = Size(w, h);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          builder: (c, child) => MediaQuery(
            data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(ts)),
            child: child!,
          ),
          home: Scaffold(
            body: Column(
              children: [
                Expanded(
                  child: SettlementPanel(
                    firstTryCorrect: 5,
                    total: 5,
                    learned: learned,
                    onReplay: () {},
                    onBackToLesson: () {},
                    completed: true,
                    pinActions: true,
                  ),
                ),
                // 模拟数学结算页外层固定的休息提示与「下一步」。
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('休息提示休息提示休息提示休息提示休息提示休息提示休息提示'),
                ),
                LxButton.primary(label: '下一步', onPressed: () {}),
              ],
            ),
          ),
        ),
      );
      expect(
        tester.getSize(find.byType(LxStars)).height,
        greaterThanOrEqualTo(44),
      );
      await tester.scrollUntilVisible(
        find.text('知识点1'),
        100,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('知识点0'), findsOneWidget);
      await tester.tap(find.text('知识点1'));
      await tester.pump();
      expect(find.text('讲解1'), findsOneWidget);
    });
  }
}
