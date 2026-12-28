// S-81-d：应用挑战 6/6（无「再玩一组」）360×640 与基础练习 5/5 宽屏 1536×800 golden，
// 证明「这一局学到了什么」在外层「提示 + 下一步 + 汇总」下仍有可见高度。
// 更新基准：flutter test --update-goldens test/widgets/settlement_viewport_golden_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

void main() {
  final learned = [
    for (var i = 0; i < 6; i++)
      SettlementLearnedItem(title: '知识点$i', explanation: '讲解$i'),
  ];
  for (final (name, w, h, replay, total) in [
    ('app6_360x640', 360, 640, false, 6),
    ('basic5_1536x800', 1536, 800, true, 5),
  ]) {
    testWidgets('golden 结算页 $name', (tester) async {
      await tester.binding.setSurfaceSize(Size(w.toDouble(), h.toDouble()));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: UiTokens.theme(),
        home: Scaffold(
          appBar: AppBar(title: const Text('课')),
          body: Column(children: [
            Expanded(
              child: SettlementPanel(
                firstTryCorrect: total,
                total: total,
                learned: learned,
                onReplay: replay ? () {} : null,
                onBackToLesson: () {},
                completed: true,
                pinActions: true,
              ),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(24, 8, 24, 16),
              child: Text('下一步提示与休息提示下一步提示与休息提示', textAlign: TextAlign.center),
            ),
            LxButton.primary(label: '下一步', onPressed: () {}),
            Text('答对 $total / $total 题'),
            const SizedBox(height: 12),
          ]),
        ),
      ));
      await tester.pump(const Duration(seconds: 2));
      expect(
        tester.getSize(find.byType(SingleChildScrollView).first).height,
        greaterThanOrEqualTo(120),
      );
      await expectLater(find.byType(MaterialApp),
          matchesGoldenFile('goldens/settlement_viewport_$name.png'));
    });
  }
}
