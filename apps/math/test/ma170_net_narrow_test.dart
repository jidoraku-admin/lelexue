// MA-170：360×640 展开图连做多题，每题「下一题」可点，题号随之推进。
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/net_judge.dart';
import 'package:lelexue_math/build/net_page.dart';

void main() {
  testWidgets('360×640 连做三题，每题「下一题」可点', (t) async {
    t.view.physicalSize = const Size(360, 640);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final all = parseNetItems(
      File('assets/pep/g3a/data/math-g3-unit01-net-items.json')
          .readAsStringSync(),
    ).where((i) => !i.foldable).take(3).toList();
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(body: NetPracticePage(items: all, groupSize: 5)),
      ),
    );
    for (var i = 0; i < all.length - 1; i++) {
      await t.tap(find.byKey(const Key('net-cannot')));
      await t.pump();
      await t.ensureVisible(find.byKey(const Key('net-next')));
      await t.tap(find.byKey(const Key('net-next')));
      await t.pump();
      expect(
        find.textContaining('第 ${i + 2} / ${all.length} 题'),
        findsOneWidget,
      );
    }
  });
}
