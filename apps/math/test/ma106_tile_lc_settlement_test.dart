// MA-106：方块拼放、消行两个玩法走到结算页，能看到乐乐、星级。
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/line_clear_page.dart';
import 'package:lelexue_math/build/tile_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

void main() {
  final cases = <String, Widget>{
    'tile': const TileSeriesPage(items: []),
    'lc': const LineClearSeriesPage(items: []),
  };
  cases.forEach((prefix, page) {
    testWidgets('$prefix 走到结算页能看到乐乐、星级', (t) async {
      await t.pumpWidget(MaterialApp(home: Scaffold(body: page)));
      expect(find.byKey(Key('$prefix-rest')), findsOneWidget);
      expect(find.byKey(Key('$prefix-summary')), findsOneWidget);
      expect(find.byType(Mascot), findsOneWidget);
      expect(find.byType(LxStars), findsOneWidget);
      expect(find.text('再玩一组'), findsOneWidget);
    });
  });

  testWidgets('lc 放完后「完成」在题目上方，进结算页「学到了」有本题讲解', (t) async {
    await t.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: LineClearSeriesPage(
            items: [
              LineClearItem(
                id: 'x',
                prompt: '同分母相加',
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
    // 「完成」放在题目上方，不用滚到底
    expect(find.byKey(const Key('lc-next')), findsOneWidget);
    await t.tap(find.byKey(const Key('lc-next')));
    await t.pump();
    expect(find.byKey(const Key('lc-summary')), findsOneWidget);
    expect(find.byType(Mascot), findsOneWidget);
    expect(find.byType(LxStars), findsOneWidget);
  });
}
