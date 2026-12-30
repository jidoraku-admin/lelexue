// MA-173：①课内能走到「闯」；②方块拼放底部按钮固定（两种屏幕）；③小检查答错题面不位移。
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/tile_judge.dart';
import 'package:lelexue_math/build/tile_page.dart';
import 'package:lelexue_math/unit01/unit01_loader.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';

import 'lesson_nav.dart';

const _learnJson = '''
{"source":"测试","authored_by":"ai","unit":1,"lessons":[
 {"lessonId":"math.g3.v1.u01.l01","screens":[
  {"type":"scene","text":"视视的问题"},
  {"type":"check","text":"小检查","check":{"stem":"从上面看正方体是什么？","options":["正方形","圆"],"answer":0,"replayScreen":0}}
 ]}
]}''';

Widget _app() => MaterialApp(
  home: mathEntryForTest(
    userId: UserId('ma173'),
    playIsland1Intro: false,
    unlockAllLessons: true,
    extraAssets: {'assets/pep/g3a/learn/unit01.json': _learnJson},
  ),
);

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

Future<void> _openLesson(WidgetTester t) async {
  await t.pumpWidget(_app());
  await t.pumpAndSettle();
  await t.tap(find.byKey(const Key('math-unit01')));
  await t.pumpAndSettle();
  await tapVisible(t, find.byKey(const Key('math-lesson-1-1')));
  await t.pumpAndSettle();
}

void main() {
  mathAutoAdvanceDelay = null;
  mathGroupSize = null;

  testWidgets('课页有「闯」，只有一关时点「闯」直接开始（不再绕地图和简介）', (t) async {
    await _openLesson(t);
    await t.ensureVisible(find.byKey(const Key('lesson-step-challenge')));
    await tapVisible(t, find.byKey(const Key('lesson-step-challenge')));
    await t.pumpAndSettle();
    // MA-300：本课闯＝应用挑战，只有 1 关，点一下就进题目。
    expect(find.text('第 1 课 闯一闯'), findsNothing);
    expect(find.byKey(const Key('map-stage-apply')), findsNothing);
    expect(find.byKey(const Key('item-progress')), findsOneWidget);
  });

  for (final size in const [Size(390, 844), Size(360, 640)]) {
    testWidgets(
      '方块拼放 ${size.width.toInt()}×${size.height.toInt()}：按钮与格数固定在底部',
      (t) async {
        t.view.physicalSize = size;
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        await t.pumpWidget(
          MaterialApp(
            home: Scaffold(body: TileSeriesPage(items: [_item()])),
          ),
        );
        final y0 = t.getTopLeft(find.byKey(const Key('tile-check'))).dy;
        expect(y0 + 48, lessThanOrEqualTo(size.height));
        await t.tap(find.byKey(const Key('tile-pick-a')));
        await t.pump();
        await t.tap(find.byKey(const Key('tile-cell-0-0')));
        await t.pump();
        expect(t.getTopLeft(find.byKey(const Key('tile-check'))).dy, y0);
        expect(find.byKey(const Key('tile-count-3')), findsOneWidget);
        expect(t.takeException(), isNull);
      },
    );
  }

  testWidgets('小检查答错：题面和选项不位移', (t) async {
    // MA-300：矮屏上答错反馈放不下时会自动滚入可见（保证「回到学习」点得到）；
    // 本用例验证的是「放得下时不位移」，所以给足高度。
    t.view.physicalSize = const Size(800, 1000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await _openLesson(t);
    await tapVisible(t, find.byKey(const Key('lesson-step-learn')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('learn-next')));
    await t.pumpAndSettle();
    final y0 = t.getTopLeft(find.byKey(const Key('learn-option-0'))).dy;
    await t.tap(find.byKey(const Key('learn-option-1')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('learn-check-hint')), findsOneWidget);
    expect(t.getTopLeft(find.byKey(const Key('learn-option-0'))).dy, y0);
  });
}
