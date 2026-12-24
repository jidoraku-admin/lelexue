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
}
