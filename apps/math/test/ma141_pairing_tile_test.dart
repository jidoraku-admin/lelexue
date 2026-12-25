// MA-141：搭配树换题后滚动复位、语义树与画面对齐；方块拼放点选放不下时提示且不收回别的块；数错数不算一次答对。
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/pairing_judge.dart';
import 'package:lelexue_math/build/pairing_page.dart';
import 'package:lelexue_math/build/tile_judge.dart';
import 'package:lelexue_math/build/tile_page.dart';
import 'package:material_ui/material_ui.dart';

TileItem _item() => TileItem(
  id: 'i1',
  prompt: '把涂色的 3×2 格拼满。',
  target: {
    for (var r = 0; r < 2; r++)
      for (var c = 0; c < 3; c++) (r, c),
  },
  pieces: [
    TilePiece(id: 'a', cells: [for (var c = 0; c < 3; c++) (0, c)]),
    TilePiece(id: 'b', cells: [for (var c = 0; c < 3; c++) (0, c)]),
  ],
  knowledgePointId: 'math.g3.v1.u06.k005',
);

void main() {
  testWidgets('搭配树换题后滚动复位到顶部（不再错位）', (t) async {
    t.view.physicalSize = const Size(390, 300);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final items = parsePairingItems(
      '{"groupSize":2,"items":['
      '{"id":"g1","itemType":"math.build","variant":"pairing","knowledgePoint":"math.g3.v1.u07.k012","mode":"roundRobin","prompt":"一","groupA":["一队","二队"]},'
      '{"id":"g2","itemType":"math.build","variant":"pairing","knowledgePoint":"math.g3.v1.u07.k012","mode":"roundRobin","prompt":"二","groupA":["一队","二队"]}'
      ']}',
    );
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(body: PairingPracticePage(items: items, groupSize: 2)),
      ),
    );
    ScrollableState sc() =>
        t.state<ScrollableState>(find.byType(Scrollable).first);
    await t.ensureVisible(find.byKey(const Key('pairing-team-0')));
    await t.pump();
    await t.tap(find.byKey(const Key('pairing-team-0')));
    await t.ensureVisible(find.byKey(const Key('pairing-team-1')));
    await t.pump();
    await t.tap(find.byKey(const Key('pairing-team-1')));
    await t.pump();
    await t.ensureVisible(find.byKey(const Key('pairing-check')));
    await t.pump();
    await t.tap(find.byKey(const Key('pairing-check')));
    await t.pump();
    await t.ensureVisible(find.byKey(const Key('pairing-next')));
    await t.pump();
    expect(sc().position.pixels, greaterThan(0));
    await t.tap(find.byKey(const Key('pairing-next')));
    await t.pump();
    expect(find.text('第 2 / 2 题'), findsOneWidget);
    expect(sc().position.pixels, 0);
  });

  testWidgets('点选放置：点已占用格放不下，提示且不收回别的块', (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(body: TileSeriesPage(items: [_item()])),
      ),
    );
    await t.tap(find.byKey(const Key('tile-pick-a')));
    await t.pump();
    await t.tap(find.byKey(const Key('tile-cell-0-0')));
    await t.pump();
    expect(find.byKey(const Key('tile-pick-a')), findsNothing); // a 已放下
    await t.tap(find.byKey(const Key('tile-pick-b')));
    await t.pump();
    // 点已被 a 占用的格子：b 放不下，a 不被收回，b 仍在手上。
    await t.tap(find.byKey(const Key('tile-cell-0-1')));
    await t.pump();
    expect(find.byKey(const Key('tile-place-hint')), findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/ma141_tile_place_hint.png'),
    );
    expect(find.byKey(const Key('tile-pick-a')), findsNothing);
    expect(find.byKey(const Key('tile-pick-b')), findsOneWidget);
    // 换到空行就放得下。
    await t.tap(find.byKey(const Key('tile-cell-1-0')));
    await t.pump();
    expect(find.byKey(const Key('tile-pick-b')), findsNothing);
    expect(find.byKey(const Key('tile-place-hint')), findsNothing);
    // 没选块时点已放的块仍可拿回。
    await t.tap(find.byKey(const Key('tile-cell-1-0')));
    await t.pump();
    expect(find.byKey(const Key('tile-pick-b')), findsOneWidget);
  });

  testWidgets('数错格数：不算一次答对，结算写 0/1；其余走到结算', (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(body: TileSeriesPage(items: [_item()])),
      ),
    );
    for (final (p, cell) in [('a', '0-0'), ('b', '1-0')]) {
      await t.tap(find.byKey(Key('tile-pick-$p')));
      await t.pump();
      await t.tap(find.byKey(Key('tile-cell-$cell')));
      await t.pump();
    }
    await t.tap(find.byKey(const Key('tile-count-5')));
    await t.tap(find.byKey(const Key('tile-check')));
    await t.pump();
    expect(find.byKey(const Key('tile-count-wrong')), findsOneWidget);
    await t.tap(find.byKey(const Key('tile-count-6')));
    await t.tap(find.byKey(const Key('tile-check')));
    await t.pump();
    await t.tap(find.byKey(const Key('tile-next')));
    await t.pump();
    expect(find.textContaining('0 / 1'), findsWidgets);
    expect(find.textContaining('1 / 1'), findsNothing);
  });

  testWidgets('选数字时按钮位置不变（选中不加对勾、不换行重排）', (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(body: TileSeriesPage(items: [_item()])),
      ),
    );
    final y0 = t.getTopLeft(find.byKey(const Key('tile-check'))).dy;
    for (var n = 0; n <= 6; n++) {
      await t.tap(find.byKey(Key('tile-count-$n')));
      await t.pump();
      expect(t.getTopLeft(find.byKey(const Key('tile-check'))).dy, y0);
    }
  });
}
