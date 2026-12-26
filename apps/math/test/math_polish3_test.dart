// 数位竖式换十后提示更新、反馈文字自动滚进可见区（不被固定按钮挡住）。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/angle_judge.dart' show AngleTarget;
import 'package:lelexue_math/build/find_angle_judge.dart';
import 'package:lelexue_math/build/find_angle_page.dart';
import 'package:lelexue_math/build/place_value_judge.dart';
import 'package:lelexue_math/build/place_value_page.dart';
import 'package:material_ui/material_ui.dart';

import 'support/find_angle_tool.dart';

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
    await doFindAngleTool(t);
    await t.tap(find.byKey(const Key('find-angle-check')));
    await t.pumpAndSettle();
    final fb = t.getRect(find.byKey(const Key('find-angle-feedback')));
    final btn = t.getRect(find.byKey(const Key('find-angle-check')));
    expect(fb.bottom, lessThanOrEqualTo(btn.top + 0.5));
  });

  testWidgets('360×640：找角换题后页面回到顶部，题干看得见', (t) async {
    await t.binding.setSurfaceSize(const Size(360, 640));
    addTearDown(() => t.binding.setSurfaceSize(null));
    FindAngleItem mk(String id, String prompt) => FindAngleItem(
      id: id,
      knowledgePointId: 'math.g3.v1.u05.k006',
      prompt: prompt,
      target: AngleTarget.right,
      corners: const [
        FindAngleCorner(id: 'a', label: '书本的一角', degrees: 90),
        FindAngleCorner(id: 'b', label: '铅笔尖', degrees: 30),
        FindAngleCorner(id: 'c', label: '屋顶的尖角', degrees: 70),
        FindAngleCorner(id: 'd', label: '打开的折扇', degrees: 130),
        FindAngleCorner(id: 'e', label: '黑板的一角', degrees: 90),
      ],
    );
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: FindAnglePracticePage(
            items: [mk('f1', '第一题题干'), mk('f2', '第二题题干')],
            groupSize: 2,
          ),
        ),
      ),
    );
    for (final id in ['a', 'e']) {
      await t.ensureVisible(find.byKey(Key('find-angle-corner-$id')));
      await t.tap(find.byKey(Key('find-angle-corner-$id')));
    }
    await doFindAngleTool(t);
    await t.tap(find.byKey(const Key('find-angle-check')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('find-angle-next')));
    await t.pumpAndSettle();
    final top = t.getTopLeft(find.byKey(const Key('find-angle-prompt'))).dy;
    expect(top, greaterThanOrEqualTo(0));
    expect(top, lessThan(200));
  });

  test('数位竖式：没发生换十时，答对的话不再说「十个换一个」', () {
    final items = parsePlaceValueItems(
      File('assets/pep/g3a/data/math-g3-unit04-place-value-items.json')
          .readAsStringSync(),
    );
    final item = items.firstWhere((i) => i.id.endsWith('pv002')); // 23×3，不用换
    final msg = placeValueFeedback(item, {0: 9, 1: 6}, {0: 3, 1: 3}, const []);
    expect(msg, contains('不用换'));
    expect(msg, isNot(contains('十个换一个')));
  });

  FindAngleItem mkAngle(String prompt) => FindAngleItem(
    id: 'g1',
    knowledgePointId: 'math.g3.v1.u05.k006',
    prompt: prompt,
    target: AngleTarget.right,
    corners: const [
      FindAngleCorner(id: 'a', label: '书本的一角', degrees: 90),
      FindAngleCorner(id: 'b', label: '铅笔尖', degrees: 30),
      FindAngleCorner(id: 'c', label: '屋顶的尖角', degrees: 70),
      FindAngleCorner(id: 'd', label: '打开的折扇', degrees: 130),
      FindAngleCorner(id: 'e', label: '黑板的一角', degrees: 90),
    ],
  );

  testWidgets('找角：没拖活动角就点「找好了」，不判题，提示先动手', (t) async {
    await t.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(body: FindAnglePracticePage(items: [mkAngle('找直角')])),
      ),
    );
    for (final id in ['a', 'e']) {
      await t.ensureVisible(find.byKey(Key('find-angle-corner-$id')));
      await t.tap(find.byKey(Key('find-angle-corner-$id')));
    }
    await t.tap(find.byKey(const Key('find-angle-check')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('find-angle-next')), findsNothing);
    expect(find.textContaining('先拖一拖活动角'), findsOneWidget);
    await doFindAngleTool(t);
    await t.tap(find.byKey(const Key('find-angle-check')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('find-angle-next')), findsOneWidget);
  });

  testWidgets('360×640：选错后题干仍固定在顶部看得见', (t) async {
    await t.binding.setSurfaceSize(const Size(360, 640));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(body: FindAnglePracticePage(items: [mkAngle('找直角')])),
      ),
    );
    await t.ensureVisible(find.byKey(const Key('find-angle-corner-b')));
    await t.tap(find.byKey(const Key('find-angle-corner-b')));
    await doFindAngleTool(t);
    await t.tap(find.byKey(const Key('find-angle-check')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('find-angle-feedback')), findsOneWidget);
    final top = t.getTopLeft(find.byKey(const Key('find-angle-prompt'))).dy;
    expect(top, greaterThanOrEqualTo(0));
    expect(top, lessThan(120));
  });

  testWidgets('数位竖式：不用换的题没有「合成区」卡片', (t) async {
    final items = parsePlaceValueItems(
      File('assets/pep/g3a/data/math-g3-unit04-place-value-items.json')
          .readAsStringSync(),
    );
    final plain = items.firstWhere((e) => e.carryPlaces.isEmpty);
    final carry = items.firstWhere((e) => e.carryPlaces.isNotEmpty);
    for (final (item, shown) in [(plain, false), (carry, true)]) {
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(body: PlaceValuePracticePage(items: [item])),
        ),
      );
      await t.pump();
      expect(
        find.byKey(const Key('pv-merge-zone')),
        shown ? findsOneWidget : findsNothing,
      );
    }
  });

  testWidgets('找角活动角：要求锐角时起始是钝角，必须拖过才算拼出来', (t) async {
    await t.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: MovableAngleTool(goal: AngleTarget.acute)),
      ),
    );
    expect(find.textContaining('拼出来了'), findsNothing);
    final pad = t.getTopLeft(find.byKey(const Key('find-angle-tool-pad')));
    // 在钝角位置按一下（左上方）不算拼出。
    final g = await t.startGesture(pad + const Offset(10, 46));
    await t.pump();
    expect(find.textContaining('拼出来了'), findsNothing);
    await g.moveTo(pad + const Offset(130, 80));
    await t.pump();
    await g.up();
    expect(find.textContaining('拼出来了'), findsOneWidget);
  });
}
