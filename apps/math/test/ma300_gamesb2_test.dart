// MA-300 游戏B追加：方块拼放格子不再缩成 16px、生活里找角手机上活动角固定、
// 分块拼分数答错有标记和讲解、长度题库不用 emoji。
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/fraction_judge.dart';
import 'package:lelexue_math/build/length_page.dart' show lengthObjectIcon;
import 'package:lelexue_math/build/fraction_page.dart';
import 'package:lelexue_math/build/find_angle_judge.dart';
import 'package:lelexue_math/build/find_angle_page.dart';
import 'package:lelexue_math/build/tile_judge.dart';
import 'package:lelexue_math/build/tile_page.dart';
import 'package:lelexue_math/mastery/mastery_tracker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

TileItem _tile34() => TileItem(
  id: 'a',
  prompt: '3 行、每行 4 个点，一共是 3×4。用两块 3×2 的块拼满，数数是几个。',
  target: {
    for (var r = 0; r < 3; r++)
      for (var c = 0; c < 4; c++) (r, c),
  },
  pieces: [
    for (final id in ['p1', 'p2'])
      TilePiece(
        id: id,
        cells: [
          for (var r = 0; r < 3; r++)
            for (var c = 0; c < 2; c++) (r, c),
        ],
      ),
  ],
  knowledgePointId: 'math.g3.v1.u04.k001',
);

void main() {
  for (final size in const [Size(360, 640), Size(1905, 840)]) {
    final w = size.width.toInt();
    testWidgets('$w 宽：方块拼放格子够大，「摆好了」在屏内', (t) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(body: TileSeriesPage(items: [_tile34()])),
        ),
      );
      final cell = t.getRect(find.byKey(const Key('tile-cell-0-0')));
      expect(
        cell.width,
        greaterThanOrEqualTo(w == 360 ? 32 : 46),
        reason: '格子太小 $cell',
      );
      final check = t.getRect(find.byKey(const Key('tile-check')));
      expect(check.bottom, lessThanOrEqualTo(size.height));
      final pick = t.getRect(find.byKey(const Key('tile-pick-p1')));
      expect(pick.width, greaterThanOrEqualTo(60), reason: '拼块被压扁 $pick');
    });
  }

  testWidgets('分块拼分数：答错带 ✗ 标题和讲解，答对带 ✓', (t) async {
    t.view.physicalSize = const Size(360, 640);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final items = parseFractionItems(
      File('assets/pep/g3a/data/math-g3-unit06-build-items.json')
          .readAsStringSync(),
    );
    final item = items[1]; // 3/4
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: FractionPracticePage(items: [item], tracker: MasteryTracker()),
        ),
      ),
    );
    final engine = t.widget<DragBuildView>(find.byType(DragBuildView)).engine;
    engine.place('s0', 'f-0');
    engine.submit();
    await t.pump();
    expect(find.text('✗ 还差一点'), findsOneWidget);
    expect(find.textContaining('少'), findsWidgets);
    expect(find.byKey(const Key('fraction-feedback')), findsOneWidget);
    await t.tap(find.byKey(const Key('feedback-continue')));
    await t.pump();
    expect(find.byKey(const Key('fraction-feedback')), findsNothing);
    engine.place('s1', 'f-1');
    engine.place('s2', 'f-2');
    await t.pump();
    engine.submit();
    await t.pump();
    expect(find.text('✓ 答对了！'), findsOneWidget);
  });

  testWidgets('360×640 生活里找角：活动角固定在题干下面，滑图片区它不动', (t) async {
    t.view.physicalSize = const Size(360, 640);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final items = parseFindAngleItems(
      File('assets/pep/g3a/data/math-g3-unit05-find-angle-items.json')
          .readAsStringSync(),
    );
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(body: FindAnglePracticePage(items: items)),
      ),
    );
    final tool = t.getRect(find.byKey(const Key('find-angle-tool')));
    expect(tool.top, greaterThan(0));
    expect(tool.bottom, lessThanOrEqualTo(330), reason: '活动角要在上半屏 $tool');
    final check = t.getRect(find.byKey(const Key('find-angle-check')));
    expect(check.bottom, lessThanOrEqualTo(640));
    await t.drag(
      find.byKey(const Key('find-angle-corner-a')),
      const Offset(0, -150),
    );
    await t.pump();
    expect(t.getRect(find.byKey(const Key('find-angle-tool'))), tool);
  });

  test('长度题库物品图标是图标键，不是 emoji', () {
    final d = jsonDecode(
      File('assets/pep/g3a/data/math-g3-unit03-build-items.json')
          .readAsStringSync(),
    ) as Map<String, dynamic>;
    var n = 0;
    for (final it in d['items'] as List) {
      final icon = ((it as Map)['object'] as Map?)?['icon'] as String?;
      if (icon == null) continue;
      n++;
      expect(icon.runes.every((r) => r < 0x2000), isTrue, reason: icon);
      expect(lengthObjectIcon(icon) != null, isTrue, reason: icon);
    }
    expect(n, greaterThan(0));
  });
}
