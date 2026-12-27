// S-78-a：结算页 360×640、390×844 golden（含外层固定底栏）。
// 更新基准：flutter test --update-goldens test/widgets/settlement_small_screen_golden_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

void main() {
  final learned = [
    for (var i = 0; i < 4; i++)
      SettlementLearnedItem(title: '知识点$i', explanation: '讲解$i'),
  ];
  for (final (w, h) in [(360, 640), (390, 844)]) {
    testWidgets('golden 结算页 $w x $h', (tester) async {
      await tester.binding.setSurfaceSize(Size(w.toDouble(), h.toDouble()));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: UiTokens.theme(),
        home: Scaffold(
          body: Column(children: [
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
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text('休息提示休息提示休息提示休息提示休息提示休息提示休息提示'),
            ),
            LxButton.primary(label: '下一步', onPressed: () {}),
          ]),
        ),
      ));
      await tester.pump(const Duration(seconds: 2));
      await expectLater(find.byType(MaterialApp),
          matchesGoldenFile('goldens/settlement_${w}x$h.png'));
    });
  }
}
