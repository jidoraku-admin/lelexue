// MA-103⑧（决定 0094）：线的延伸两个按钮在窄屏上写满当前状态，不截成省略号。
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/geometry_judge.dart';
import 'package:lelexue_math/build/geometry_page.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('窄屏（360 宽）按钮文字完整、随状态变化，无溢出', (t) async {
    t.view.physicalSize = const Size(360, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: GeometryPracticePage(
            items: [
              GeometryItem(
                id: 'g1',
                knowledgePointId: 'math.g3.v1.u05.k001',
                prompt: '摆出一条线段',
                targetKind: LineKind.segment,
              ),
            ],
            groupSize: 1,
          ),
        ),
      ),
    );
    for (final k in ['geometry-left', 'geometry-right']) {
      final label = find.descendant(
        of: find.byKey(Key(k)),
        matching: find.byType(Text),
      );
      final text = t.widget<Text>(label.first);
      final ro = t.renderObject<RenderParagraph>(label.first);
      expect(ro.didExceedMaxLines, isFalse, reason: '$k 文字被截断');
      expect(text.data, contains('点延伸'));
    }
    await t.tap(find.byKey(const Key('geometry-left')));
    await t.pump();
    expect(find.textContaining('左端：延伸（点收回）'), findsOneWidget);
    expect(find.textContaining('右端：端点（点延伸）'), findsOneWidget);
    expect(t.takeException(), isNull);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/ma103_geometry_buttons.png'),
    );
  });
}
