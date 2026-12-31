// 数学好玩度补强：消行连消与算式顺序、活动角、十块成捆与换位提示。
import 'package:lelexue_math/build/angle_judge.dart' show AngleTarget;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/find_angle_judge.dart';
import 'package:lelexue_math/build/find_angle_page.dart';
import 'package:lelexue_math/build/line_clear_page.dart';
import 'package:lelexue_math/build/place_value_judge.dart';
import 'package:lelexue_math/build/place_value_page.dart';
import 'package:material_ui/material_ui.dart';

import 'support/find_angle_tool.dart';

Future<void> _place(WidgetTester t, int piece, int row) async {
  await t.tap(find.byKey(Key('lc-piece-$piece')));
  await t.tap(find.byKey(Key('lc-row-$row')));
  await t.pump();
}

void main() {
  testWidgets('消行：算式按从小到大写，连消有提示', (t) async {
    await t.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: LineClearPage(
              item: LineClearItem(
                id: 'x',
                prompt: 'p',
                capacities: [5, 4, 3],
                pieces: [3, 2, 4, 3],
                knowledgePointId: 'math.g3.v1.u04.k004',
              ),
            ),
          ),
        ),
      ),
    );
    await _place(t, 0, 0); // 3 进 5
    await _place(t, 0, 0); // 2 进 5 → 消
    expect(find.textContaining('2+3=5'), findsOneWidget);
    expect(find.byKey(const Key('lc-combo')), findsOneWidget);
    expect(find.text('已消 1 行'), findsOneWidget);
    await _place(t, 0, 0); // 4 进 4 → 连消
    expect(find.textContaining('连消 2 行'), findsOneWidget);
    expect(find.textContaining('连消 ×2'), findsOneWidget);
  });

  testWidgets('活动角：拖到直角旁吸附，显示「正好是直角」', (t) async {
    await t.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: Center(child: MovableAngleTool())),
      ),
    );
    expect(find.text('拖一拖橙色的边试试'), findsOneWidget);
    final pad = t.getTopLeft(find.byKey(const Key('find-angle-tool-pad')));
    // 顶点 (40, 98)；拖到正上方 → 90°。
    await t.dragFrom(pad + const Offset(130, 98), const Offset(-90, -60));
    await t.pump();
    expect(find.text('现在这个角：正好是直角'), findsOneWidget);
    await t.dragFrom(pad + const Offset(40, 8), const Offset(-30, 40));
    await t.pump();
    expect(find.text('现在这个角：比直角大（钝角）'), findsOneWidget);
  });

  testWidgets('找角：找全后出现收获', (t) async {
    const item = FindAngleItem(
      id: 'f',
      knowledgePointId: 'math.g3.v1.u05.k006',
      prompt: 'p',
      target: AngleTarget.right,
      corners: [
        FindAngleCorner(id: 'a', label: '书本的一角', degrees: 90),
        FindAngleCorner(id: 'b', label: '铅笔尖', degrees: 30),
      ],
      hint: '直角方方正正。',
    );
    await t.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: FindAnglePracticePage(items: [item])),
      ),
    );
    await t.tap(find.byKey(const Key('find-angle-corner-a')));
    await doFindAngleTool(t);
    await t.tap(find.byKey(const Key('find-angle-check')));
    await t.pump();
    expect(find.textContaining('收获：找到了 书本的一角'), findsOneWidget);
  });

  testWidgets('数位竖式：满十成捆，换完有提示', (t) async {
    final items = parsePlaceValueItems(
      File('assets/pep/g3a/data/math-g3-unit04-place-value-items.json')
          .readAsStringSync(),
    );
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PlaceValuePracticePage(items: items.take(1).toList()),
        ),
      ),
    );
    for (var i = 0; i < 3; i++) {
      await t.tap(find.byKey(const Key('pv-group-0')));
      await t.pump();
    }
    expect(find.byKey(const Key('pv-bundle-0-0')), findsOneWidget);
    await t.tap(find.byKey(const Key('pv-ten-0')));
    await t.pump();
    expect(find.byKey(const Key('pv-bundle-0-0')), findsNothing);
    expect(find.byKey(const Key('pv-note')), findsOneWidget);
  });

  testWidgets('活动角：有动手任务，拖出符合要求的角后说「拼出来了」', (t) async {
    await t.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(child: MovableAngleTool(goal: AngleTarget.obtuse)),
        ),
      ),
    );
    expect(find.text('试一试：拖出一个比直角大的角'), findsOneWidget);
    final pad = t.getTopLeft(find.byKey(const Key('find-angle-tool-pad')));
    await t.dragFrom(pad + const Offset(130, 98), const Offset(-110, -30));
    await t.pump();
    expect(find.textContaining('拼出来了'), findsOneWidget);
  });
}
