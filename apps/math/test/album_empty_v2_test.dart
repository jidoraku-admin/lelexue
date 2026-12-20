import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/learn/learn_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart' show LxEmptyState;

void main() {
  testWidgets('知识卡册空状态用共通 LxEmptyState', (t) async {
    await t.pumpWidget(const MaterialApp(home: KnowledgeAlbumPage(cards: [])));
    expect(find.byKey(const Key('album-empty')), findsOneWidget);
    expect(find.byType(LxEmptyState), findsOneWidget);
    expect(find.text('学完一课，就能收到一张知识卡。'), findsOneWidget);
  });
}
