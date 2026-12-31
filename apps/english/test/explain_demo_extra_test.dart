import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/ui/explain_screens.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('讲解页演示：u5-a、u5-c 有变色演示，u6-c 有 7 点大钟，其他课没有', () {
    expect(explainDemoExtra('u5-a'), isNotNull);
    expect(explainDemoExtra('u5-c'), isNotNull);
    expect(explainDemoExtra('u6-c'), isNotNull);
    expect(explainDemoExtra('u1-a'), isNull);
  });

  testWidgets('点一点物体换颜色，句子跟着变', (t) async {
    await t.pumpWidget(
      MaterialApp(home: Scaffold(body: explainDemoExtra('u5-a'))),
    );
    expect(find.text("What colour is it? It's red."), findsOneWidget);
    await t.tap(find.byKey(const Key('explain-color-tap')));
    await t.pump();
    expect(find.text("What colour is it? It's yellow."), findsOneWidget);
  });

  test('讲解里 cut、seven 用专门的画', () {
    final v = explainScreenVisual(
      "说整点：It's seven o'clock. 认 cut、eat、cake。",
      Icons.menu_book,
    );
    expect(
      v.arts.any((a) => a != null && a.endsWith('seven-oclock.svg')),
      isTrue,
    );
    expect(v.arts.any((a) => a != null && a.endsWith('cut-cake.svg')), isTrue);
  });
}
