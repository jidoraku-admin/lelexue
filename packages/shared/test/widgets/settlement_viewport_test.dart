// S-81-d：应用挑战（无「再玩一组」）与基础练习宽屏结算页，嵌进「顶栏 + 外层固定提示/下一步/汇总」后，
// 「这一局学到了什么」所在滚动区高度不为 0（至少放得下标题与一行知识点），且能滚动到全部条目。
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

void main() {
  final learned = [
    for (var i = 0; i < 6; i++)
      SettlementLearnedItem(title: '知识点$i', explanation: '讲解$i'),
  ];
  for (final (name, replay, total) in [
    ('数学应用挑战 6/6', false, 6),
    ('基础练习 5/5', true, 5),
  ]) {
    for (final (w, h) in [(360, 560), (360, 640), (390, 844), (1536, 800)]) {
      testWidgets('$name $w x $h：学到了什么视口有高度', (tester) async {
        final shot = GlobalKey();
        tester.view.physicalSize = Size(w.toDouble(), h.toDouble());
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          MaterialApp(
            theme: UiTokens.theme(),
            home: RepaintBoundary(
              key: shot,
              child: Scaffold(
                appBar: AppBar(title: const Text('课')),
                body: Column(
                  children: [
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
                      padding: EdgeInsets.fromLTRB(24, 8, 24, 0),
                      child: Text(
                        '下一步：这一课的练习都做完啦，回到课页看看下一课。',
                        textAlign: TextAlign.center,
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.fromLTRB(24, 0, 24, 16),
                      child: Text(
                        '视视：站起来动一动，让眼睛休息一下吧。进度已经记好了，想继续随时回来。',
                        textAlign: TextAlign.center,
                      ),
                    ),
                    LxButton.primary(label: '下一步', onPressed: () {}),
                    Text('答对 $total / $total 题'),
                    const SizedBox(height: 12),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(seconds: 1));
        expect(tester.takeException(), isNull);
        final vp = tester.getSize(find.byType(SingleChildScrollView).first);
        expect(
          vp.height,
          greaterThanOrEqualTo(120),
          reason: '滚动视口高度 ${vp.height}',
        );
        if (w == 390 && !replay) {
          // 0094 golden：应用挑战结算页嵌进外层壳后，「这一局学到了什么」区域有可见高度。
          await expectLater(
            find.byKey(shot),
            matchesGoldenFile('../goldens/settlement_viewport_390x844.png'),
          );
        }
        await tester.scrollUntilVisible(
          find.text('知识点5'),
          100,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('这一局学到了什么'), findsOneWidget);
      });
    }
  }
}
