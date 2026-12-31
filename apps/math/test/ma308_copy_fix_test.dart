// MA-308：sweep-2 里文案与画面/数据不符的几处。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/measure_judge.dart';
import 'package:lelexue_math/build/pairing_judge.dart';
import 'package:lelexue_math/build/pairing_page.dart';
import 'package:lelexue_math/build/sum_pick_judge.dart';
import 'package:lelexue_math/build/tile_judge.dart';
import 'package:lelexue_math/build/tile_page.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('u6 方块拼放：题干写「2×2」时板子就是 2×2（4 格），不是 3×3', (t) async {
    t.view.physicalSize = const Size(900, 1200);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final item = TileItem(
      id: 'u6',
      prompt: '一块方板平均分成 4 格（2×2），要拼出 3/4：把涂色的 3 格拼满。',
      target: {(0, 0), (0, 1), (1, 0)},
      pieces: [
        TilePiece(id: 'a', cells: [(0, 0), (0, 1)]),
        TilePiece(id: 'b', cells: [(0, 0)]),
      ],
      knowledgePointId: 'math.g3.v1.u06.k005',
    );
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(body: TilePracticePage(item: item)),
      ),
    );
    expect(find.byKey(const Key('tile-cell-1-1')), findsOneWidget);
    expect(find.byKey(const Key('tile-cell-2-0')), findsNothing);
    expect(find.byKey(const Key('tile-cell-0-2')), findsNothing);
  });

  test('u3l5 估苹果：一块 100 克的砝码不算平衡，两块 100 克才算', () {
    final items = parseMassItems(
      File(
        'assets/pep/g3a/data/math-g3-unit03-measure-items.json',
      ).readAsStringSync(),
    );
    final apple = items.firstWhere((i) => i.objectName == '一个苹果');
    expect(judgeMass(apple, [100]).tilt, isNot(BalanceTilt.level));
    expect(judgeMass(apple, [100, 100]).tilt, BalanceTilt.level);
  });

  test('u3l3 凑数框选：本单元各题「学到了什么」标题互不相同', () {
    final items = parseSumPickItems(
      File(
        'assets/pep/g3a/data/math-g3-unit03-sum-pick-items.json',
      ).readAsStringSync(),
    );
    final titles = [for (final i in items) i.learnedTitle];
    expect(titles.toSet().length, titles.length, reason: '$titles');
  });

  testWidgets('u7l5 搭配树：面包、米饭、面条的图标各不相同（对照基准图）', (t) async {
    t.view.physicalSize = const Size(900, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final items = parsePairingItems(
      File(
        'assets/pep/g3a/data/math-g3-unit07-pairing-items.json',
      ).readAsStringSync(),
    ).where((i) => i.groupA.contains('面包')).toList();
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RepaintBoundary(
            key: const Key('foods'),
            child: PairingPracticePage(items: items, groupSize: 1),
          ),
        ),
      ),
    );
    await t.pump();
    await expectLater(
      find.byKey(const Key('foods')),
      matchesGoldenFile('goldens/ma308_pairing_foods.png'),
    );
  });
}
