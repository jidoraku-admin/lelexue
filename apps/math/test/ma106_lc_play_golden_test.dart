// MA-106（决定 0094）：方块消行真点着玩到结算页的 golden 图——含乐乐、星级、下一步。
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/line_clear_page.dart';
import 'package:lelexue_math/build/math_settlement.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

void main() {
  testWidgets('消行点着玩完一关到结算页 golden', (t) async {
    t.view.physicalSize = const Size(800, 1200);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MathStepFlow(
            isLast: false,
            onNext: () {},
            child: const LineClearSeriesPage(
              items: [
                LineClearItem(
                  id: 'x',
                  prompt: '3+2=5',
                  capacities: [5],
                  pieces: [3, 2],
                  knowledgePointId: 'math.g3.v1.u06.k006',
                ),
              ],
            ),
          ),
        ),
      ),
    );
    for (var i = 0; i < 2; i++) {
      await t.tap(find.byKey(const Key('lc-piece-0')));
      await t.tap(find.byKey(const Key('lc-row-0')));
      await t.pump();
    }
    await t.tap(find.byKey(const Key('lc-next')));
    await t.pumpAndSettle();
    expect(find.byType(Mascot), findsOneWidget);
    expect(find.byType(LxStars), findsOneWidget);
    expect(find.text('下一步'), findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/ma106_lc_play_settlement.png'),
    );
  });
}
