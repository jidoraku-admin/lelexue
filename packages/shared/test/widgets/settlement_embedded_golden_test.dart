// S-81-a：真实 SettlementPanel 嵌进课页壳（顶栏 + 外层固定休息提示与「下一步」）的三尺寸 golden。
// 更新基准：flutter test --update-goldens test/widgets/settlement_embedded_golden_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

void main() {
  final learned = [
    for (var i = 0; i < 5; i++)
      SettlementLearnedItem(title: '知识点$i', explanation: '讲解$i'),
  ];
  for (final replay in [true, false]) {
    for (final (w, h) in [(360, 640), (390, 844), (1536, 800)]) {
      final tag = replay ? 'replay' : 'plain';
      testWidgets('嵌入课页壳 $w x $h 再玩一组=$replay', (tester) async {
        tester.view.physicalSize = Size(w.toDouble(), h.toDouble());
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: UiTokens.theme(),
          home: Scaffold(
            appBar: AppBar(title: const Text('基础练习')),
            body: Column(children: [
              Expanded(
                child: SettlementPanel(
                  firstTryCorrect: 5,
                  total: 5,
                  rewardText: '这一轮完成啦，下一站再见！',
                  learned: learned,
                  onReplay: replay ? () {} : null,
                  onBackToLesson: () {},
                  completed: true,
                  pinActions: true,
                ),
              ),
              const Padding(
                padding: EdgeInsets.all(16),
                child: Text('视视：站起来动一动，让眼睛休息一下吧。进度已经记好了，想继续随时回来。'),
              ),
              LxButton.primary(label: '下一步', onPressed: () {}),
              const Text('本轮答对 5 / 5 题'),
              const SizedBox(height: 12),
            ]),
          ),
        ));
        await tester.pump(const Duration(seconds: 2));
        expect(tester.takeException(), isNull);
        final stars = tester.getRect(find.byType(LxStars));
        expect(stars.height, greaterThanOrEqualTo(44));
        expect(
            tester.getSize(find.text('一次答对 5 / 5 题')).height, greaterThan(0));
        expect(tester.getSize(find.text('这一局学到了什么')).height, greaterThan(0));
        for (final b in find.byType(LxButton).evaluate()) {
          final r = tester.getRect(find.byWidget(b.widget));
          expect(r.overlaps(stars), isFalse, reason: '按钮不盖星');
        }
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('goldens/settlement_embedded_${w}x${h}_$tag.png'),
        );
      });
    }
  }
}
