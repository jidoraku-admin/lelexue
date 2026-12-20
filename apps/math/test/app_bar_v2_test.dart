import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/layout/math_layout.dart';
import 'package:lelexue_math/learn/learn_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart' show LxColors;

void main() {
  testWidgets('知识卡册顶栏用 v2 令牌', (t) async {
    await t.pumpWidget(const MaterialApp(home: KnowledgeAlbumPage(cards: [])));
    final bar = t.widget<AppBar>(find.byType(AppBar));
    expect(bar.backgroundColor, LxColors.background);
    expect(bar.elevation, 0);
    expect(find.text('知识卡册'), findsOneWidget);
  });

  testWidgets('mathAppBar 标题加粗', (t) async {
    await t.pumpWidget(MaterialApp(home: Scaffold(appBar: mathAppBar('测试'))));
    final text = t.widget<Text>(find.text('测试'));
    expect(text.style?.fontWeight, FontWeight.w800);
  });
}
