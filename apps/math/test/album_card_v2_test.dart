import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/learn/learn_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart' show LxCard;

void main() {
  testWidgets('知识卡册卡片用共通 LxCard，不用默认 Material Card', (t) async {
    await t.pumpWidget(
      const MaterialApp(
        home: KnowledgeAlbumPage(
          cards: [
            (title: '认识角', points: ['角有一个顶点']),
          ],
        ),
      ),
    );
    expect(find.byType(LxCard), findsOneWidget);
    expect(find.byType(Card), findsNothing);
    expect(find.text('认识角'), findsOneWidget);
  });
}
