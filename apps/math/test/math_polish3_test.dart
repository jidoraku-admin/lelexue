// 数位竖式换十后提示更新、反馈文字自动滚进可见区（不被固定按钮挡住）。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/angle_judge.dart' show AngleTarget;
import 'package:lelexue_math/build/find_angle_judge.dart';
import 'package:lelexue_math/build/find_angle_page.dart';
import 'package:lelexue_math/build/place_value_judge.dart';
import 'package:lelexue_math/build/place_value_page.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('数位竖式：答错后再换十，旧提示消失、换十提示出现', (t) async {
    final items = parsePlaceValueItems(
      File('assets/pep/g3a/data/math-g3-unit04-place-value-items.json')
          .readAsStringSync(),
    );
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(body: PlaceValuePracticePage(items: [items.first])),
      ),
    );
    for (var i = 0; i < 3; i++) {
      await t.tap(find.byKey(const Key('pv-group-0')));
      await t.pump();
    }
    await t.tap(find.byKey(const Key('pv-check')));
    await t.pump();
    expect(find.byKey(const Key('place-value-feedback')), findsOneWidget);
    await t.tap(find.byKey(const Key('pv-ten-0')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('place-value-feedback')), findsNothing);
    expect(find.byKey(const Key('pv-note')), findsOneWidget);
  });

  testWidgets('360×640：找角答错提示滚进可见区，不在固定按钮下面', (t) async {
    await t.binding.setSurfaceSize(const Size(360, 640));
    addTearDown(() => t.binding.setSurfaceSize(null));
    const item = FindAngleItem(
      id: 'f',
      knowledgePointId: 'math.g3.v1.u05.k006',
      prompt: 'p',
      target: AngleTarget.right,
      corners: [
        FindAngleCorner(id: 'a', label: '书本的一角', degrees: 90),
        FindAngleCorner(id: 'b', label: '铅笔尖', degrees: 30),
        FindAngleCorner(id: 'c', label: '屋顶的尖角', degrees: 70),
        FindAngleCorner(id: 'd', label: '打开的折扇', degrees: 130),
        FindAngleCorner(id: 'e', label: '黑板的一角', degrees: 90),
      ],
    );
    await t.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: FindAnglePracticePage(items: [item])),
      ),
    );
    await t.tap(
      find.byKey(const Key('find-angle-corner-b')),
      warnIfMissed: false,
    );
    await t.ensureVisible(find.byKey(const Key('find-angle-corner-b')));
    await t.tap(find.byKey(const Key('find-angle-corner-b')));
    await t.tap(find.byKey(const Key('find-angle-check')));
    await t.pumpAndSettle();
    final fb = t.getRect(find.byKey(const Key('find-angle-feedback')));
    final btn = t.getRect(find.byKey(const Key('find-angle-check')));
    expect(fb.bottom, lessThanOrEqualTo(btn.top + 0.5));
  });
}
