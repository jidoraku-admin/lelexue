import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lelexue_math/units/final_map.dart';

MapStage _s(String id) => MapStage(
      id: id,
      sourcePage: PlayKind.expr,
      knowledgePointId: 'k',
      itemFrom: 0,
      itemTo: 3,
    );

void main() {
  for (final (w, h) in const [(1905.0, 840.0), (360.0, 640.0)]) {
    testWidgets('闯地图两关 ${w.toInt()}×${h.toInt()}：「第 1 关」与「去闯关」首屏可见', (t) async {
      t.view.physicalSize = Size(w, h);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(MaterialApp(
        home: FinalMapPage(
          title: '第 2 课 闯一闯',
          stages: [_s('a'), _s('b')],
          stageTitle: (s) => '运算顺序排一排',
          stageBuilder: (c, s, d) => const SizedBox(),
        ),
      ));
      await t.pumpAndSettle();
      final card = t.getRect(find.byKey(const Key('map-stage-a')));
      expect(card.bottom, lessThanOrEqualTo(h), reason: '第 1 关卡片不被挤出首屏');
      expect(find.text('去闯关').first, findsOneWidget);
      final btn = t.getRect(find.text('去闯关').first);
      expect(btn.bottom, lessThanOrEqualTo(h));
      if (w >= 900) {
        expect(find.byKey(const Key('map-wide-big')), findsOneWidget);
        // 宽屏左图右卡：图在卡的左边。
        expect(card.left, greaterThan(w / 2 - 200));
      }
    });
  }
}
