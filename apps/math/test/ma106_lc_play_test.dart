// MA-106（决定 0094）：方块消行真点着玩——点块、点行、点「完成」，走到结算页见乐乐、星级、下一步。
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/line_clear_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

void main() {
  testWidgets('消行点着玩完一关，点「完成」到结算页', (t) async {
    await t.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: LineClearSeriesPage(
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
    );
    for (var i = 0; i < 2; i++) {
      await t.tap(find.byKey(const Key('lc-piece-0')));
      await t.tap(find.byKey(const Key('lc-row-0')));
      await t.pump();
    }
    expect(find.byKey(const Key('lc-done')), findsOneWidget);
    await t.tap(find.byKey(const Key('lc-next')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('lc-rest')), findsOneWidget);
    expect(find.byType(Mascot), findsOneWidget);
    expect(find.byType(LxStars), findsOneWidget);
    expect(find.text('再玩一组'), findsOneWidget);
  });
}
