// MA-104 方块拼放判定与拖放原型。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/tile_judge.dart';
import 'package:lelexue_math/build/tile_page.dart';
import 'package:material_ui/material_ui.dart';

final _item = TileItem(
  id: 't1',
  prompt: '用两块拼满 2×3 的格子',
  target: {
    for (var r = 0; r < 2; r++)
      for (var c = 0; c < 3; c++) (r, c),
  },
  pieces: const [
    TilePiece(id: 'a', cells: [(0, 0), (0, 1), (1, 0), (1, 1)]),
    TilePiece(id: 'b', cells: [(0, 0), (1, 0)]),
  ],
);

void main() {
  test('分数方块拼放数据可解析，块总格数等于目标格数', () {
    final src = File('assets/pep/g3a/data/math-g3-unit06-tile-items.json')
        .readAsStringSync();
    final items = parseTileItems(src);
    expect(items.length, inInclusiveRange(4, 5));
    for (final it in items) {
      expect(it.pieces.fold<int>(0, (s, p) => s + p.area), it.targetArea);
    }
  });

  test('面积方块拼放数据可解析，块总格数等于目标格数', () {
    final src = File('assets/pep/g3a/data/math-g3-unit07-tile-items.json')
        .readAsStringSync();
    final items = parseTileItems(src);
    expect(items, hasLength(5));
    for (final it in items) {
      expect(it.pieces.fold<int>(0, (s, p) => s + p.area), it.targetArea);
    }
  });

  test('第 4 单元乘法面积方块数据可解析，块总格数等于目标格数', () {
    final src = File('assets/pep/g3a/data/math-g3-unit04-tile-items.json')
        .readAsStringSync();
    final items = parseTileItems(src);
    expect(items, hasLength(5));
    for (final it in items) {
      expect(it.pieces.fold<int>(0, (s, p) => s + p.area), it.targetArea);
    }
  });

  test('块总格数与目标不符时抛 FormatException', () {
    const bad =
        '{"items":[{"id":"x","itemType":"math.build","variant":"tile_fraction",'
        '"knowledgePoint":"math.g3.v1.u06.k005","prompt":"p","target":["##"],'
        '"pieces":[{"id":"a","shape":["#"]}]}]}';
    expect(() => parseTileItems(bad), throwsFormatException);
  });

  test('拼满：不多不少才对', () {
    expect(judgeTiles(_item, {'a': (0, 0), 'b': (0, 2)}).correct, isTrue);
  });

  test('缺了：只放一块，标出没盖到的格子', () {
    final r = judgeTiles(_item, {'a': (0, 0)});
    expect(r.correct, isFalse);
    expect(r.missing, {(0, 2), (1, 2)});
    expect(r.extra, isEmpty);
  });

  test('多出：叠放与越界都标成多出', () {
    final r = judgeTiles(_item, {'a': (0, 0), 'b': (0, 1)});
    expect(r.correct, isFalse);
    expect(r.extra, {(0, 1), (1, 1)});
    final out = judgeTiles(_item, {'a': (0, 0), 'b': (0, 3)});
    expect(out.extra, {(0, 3), (1, 3)});
    expect(out.missing, {(0, 2), (1, 2)});
  });

  test('空盘判错，反馈不泄露具体格子', () {
    final r = judgeTiles(_item, {});
    expect(r.correct, isFalse);
    expect(tileFeedback(r), contains('没盖住'));
    expect(
      tileFeedback(judgeTiles(_item, {'a': (0, 0), 'b': (0, 2)})),
      contains('正好'),
    );
  });

  testWidgets('拖放原型：拖两块进格子后摆好了触发完成', (tester) async {
    var done = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Material(
          child: Align(
            alignment: Alignment.topLeft,
            child: TilePracticePage(item: _item, onDone: () => done = true),
          ),
        ),
      ),
    );
    final board = tester.getTopLeft(find.byKey(const Key('tile-board')));

    Future<void> drag(String id, Offset cellOffset) async {
      final from = tester.getTopLeft(find.byKey(Key('tile-piece-$id')));
      final g = await tester.startGesture(from + const Offset(5, 5));
      await g.moveTo(board + cellOffset + const Offset(5, 5));
      await g.up();
      await tester.pump();
    }

    await drag('a', Offset.zero);
    await drag('b', const Offset(80, 0));
    await tester.tap(find.byKey(const Key('tile-count-6')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('tile-check')));
    await tester.pump();
    expect(find.text('正好拼满，一格不多一格不少！'), findsOneWidget);
    expect(done, isTrue);
  });

  testWidgets('一组关卡：拼满后出现下一关', (tester) async {
    final items = [
      for (final id in ['s1', 's2'])
        TileItem(
          id: id,
          prompt: 'p',
          target: {(0, 0)},
          pieces: const [
            TilePiece(id: 'a', cells: [(0, 0)]),
          ],
          knowledgePointId: 'math.g3.v1.u06.k005',
        ),
    ];
    await tester.pumpWidget(
      MaterialApp(
        home: Material(
          child: Align(
            alignment: Alignment.topLeft,
            child: TileSeriesPage(items: items),
          ),
        ),
      ),
    );
    expect(find.text('第 1 / 2 关'), findsOneWidget);
    final board = tester.getTopLeft(find.byKey(const Key('tile-board')));
    final from = tester.getTopLeft(find.byKey(const Key('tile-piece-a')));
    final g = await tester.startGesture(from + const Offset(5, 5));
    await g.moveTo(board + const Offset(5, 5));
    await g.up();
    await tester.pump();
    await tester.tap(find.byKey(const Key('tile-count-1')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('tile-check')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('tile-next')));
    await tester.pump();
    expect(find.text('第 2 / 2 关'), findsOneWidget);
  });

  testWidgets('点选备用：点块再点格子放下，点已放的块拿回', (tester) async {
    var done = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Material(
          child: Align(
            alignment: Alignment.topLeft,
            child: TilePracticePage(item: _item, onDone: () => done = true),
          ),
        ),
      ),
    );
    Future<void> put(String id, int r, int c) async {
      await tester.tap(find.byKey(Key('tile-pick-$id')));
      await tester.pump();
      await tester.tap(find.byKey(Key('tile-cell-$r-$c')));
      await tester.pump();
    }

    await put('a', 0, 0);
    await tester.tap(find.byKey(const Key('tile-cell-0-0'))); // 点已放的块：拿回
    await tester.pump();
    expect(find.byKey(const Key('tile-piece-a')), findsOneWidget);
    await put('a', 0, 0);
    await put('b', 0, 2);
    await tester.tap(find.byKey(const Key('tile-count-6')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('tile-check')));
    await tester.pump();
    expect(done, isTrue);
  });

  testWidgets('MA-108：没数对格数点「摆好了」不判，提示再数一数', (tester) async {
    var done = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Material(
          child: Align(
            alignment: Alignment.topLeft,
            child: TilePracticePage(item: _item, onDone: () => done = true),
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('tile-pick-a')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('tile-cell-0-0')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('tile-check')));
    await tester.pump();
    expect(find.byKey(const Key('tile-count-wrong')), findsOneWidget);
    expect(done, isFalse);
    await tester.tap(find.byKey(const Key('tile-count-3')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('tile-check')));
    await tester.pump();
    expect(find.byKey(const Key('tile-count-wrong')), findsOneWidget);
    await tester.tap(find.byKey(const Key('tile-count-4')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('tile-check')));
    await tester.pump();
    expect(find.byKey(const Key('tile-count-wrong')), findsNothing);
    expect(find.byKey(const Key('tile-feedback')), findsOneWidget);
  });
}
