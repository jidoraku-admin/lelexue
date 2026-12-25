// MA-102：展开图折叠到一半、折好后的画面（决定 0094：截图 = golden）。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/net_judge.dart';
import 'package:lelexue_math/build/net_page.dart';
import 'package:material_ui/material_ui.dart';

NetItem _foldable() => parseNetItems(
  File('assets/pep/g3a/data/math-g3-unit01-net-items.json').readAsStringSync(),
).firstWhere((i) => i.foldable);

void main() {
  testWidgets('折叠中面片可辨认；折好后盒子出现并能点到下一步', (t) async {
    final it = _foldable();
    t.view.physicalSize = const Size(900, 1800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(body: NetPracticePage(items: [it], groupSize: 1)),
      ),
    );
    for (final e in it.faces.entries) {
      if (e.key == it.fixedPiece) continue;
      await t.tap(find.byKey(Key('net-piece-${e.key}')));
      await t.pump();
      await t.tap(find.byKey(Key('net-slot-${e.value}')));
      await t.pump();
    }
    await t.tap(find.byKey(const Key('net-fold')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/ma102_net_folding.png'),
    );
    await t.pump(const Duration(seconds: 2));
    expect(find.byKey(const Key('net-folded-box')), findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/ma102_net_folded.png'),
    );
    await t.tap(find.byKey(const Key('net-next')));
    await t.pump();
    expect(find.byKey(const Key('net-summary')), findsOneWidget);
  });
}
