// MA-103②：条块搭长度放满 10 块时，拼板按比例缩放，「清空/检查」按钮仍在屏内（决定 0094：截图 = golden）。
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/length_judge.dart';
import 'package:lelexue_math/build/length_page.dart';
import 'package:material_ui/material_ui.dart';

const _item = LengthItem(
  id: 'g1',
  knowledgePointId: 'math.g3.v1.u03.k001',
  prompt: '用条块搭出 1 分米长。',
  targetMm: 100,
  allowedUnits: ['mm', 'cm', 'dm'],
);

void main() {
  testWidgets('条块放满 10 块：拼板与按钮都在画面内', (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: LengthPracticePage(items: [_item])),
      ),
    );
    await t.pump();
    for (var i = 0; i < 10; i++) {
      await t.tap(find.byKey(const Key('length-add-cm')));
      await t.pump();
    }
    final screen = Offset.zero & const Size(390, 844);
    expect(
      screen.contains(t.getCenter(find.byKey(const Key('length-check')))),
      isTrue,
    );
    expect(
      screen.contains(t.getCenter(find.byKey(const Key('length-clear')))),
      isTrue,
    );
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/ma103_length_full.png'),
    );
  });
}
