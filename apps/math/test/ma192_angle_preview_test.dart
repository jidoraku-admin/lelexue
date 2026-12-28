// MA-192：角卡拼搭——放卡、撤回、清空后，上方的角预览立刻跟着变（不停在旧角上）。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/angle_judge.dart';
import 'package:lelexue_math/build/angle_page.dart';
import 'package:lelexue_math/mastery/mastery_tracker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

AnglePreviewPainter _painter(WidgetTester t) {
  final cp = t.widget<CustomPaint>(find.byKey(const Key('angle-preview')));
  return cp.painter! as AnglePreviewPainter;
}

void main() {
  final items = parseAngleItems(
    File('assets/pep/g3a/data/math-g3-unit05-build-items.json')
        .readAsStringSync(),
  );
  for (final size in const [Size(390, 844), Size(360, 640)]) {
    testWidgets('${size.width.toInt()}×${size.height.toInt()}：放卡/撤回/清空后预览同步', (
      t,
    ) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AnglePracticePage(
              items: [items.first],
              tracker: MasteryTracker(),
            ),
          ),
        ),
      );
      Future<void> tapText(String s, {int at = 0}) async {
        await t.ensureVisible(find.text(s).at(at));
        await t.tap(find.text(s).at(at));
        await t.pump();
        await t.pump(const Duration(milliseconds: 50));
      }

      expect(_painter(t).sweeps, isEmpty);
      await tapText('半直角卡'); // 选中
      await t.tap(find.byKey(const ValueKey('slot-s0')));
      await t.pump();
      await t.pump(const Duration(milliseconds: 50));
      expect(_painter(t).halfCards, 1, reason: '放一张半直角卡后预览画出 45°');
      await tapText('直角卡');
      await t.tap(find.byKey(const ValueKey('slot-s1')));
      await t.pump();
      await t.pump(const Duration(milliseconds: 50));
      expect(_painter(t).rightCards, 1);
      expect(_painter(t).halfCards, 1);
      await tapText('撤回');
      expect(_painter(t).rightCards, 0, reason: '撤回后预览回到只剩半直角');
      expect(_painter(t).halfCards, 1);
      await tapText('清空');
      expect(_painter(t).sweeps, isEmpty, reason: '清空后预览回到空');
      // 读屏/无障碍点按没有指针抬手：直接改摆放（相当于语义动作），预览也要跟上。
      final engine = t.widget<DragBuildView>(find.byType(DragBuildView)).engine;
      engine.place('s2', 'r-1');
      await t.pump(); // 引擎本身不通知
      await t.pumpAndSettle(const Duration(milliseconds: 50));
      expect(_painter(t).rightCards, 1, reason: '无指针事件时预览也同步');
    });
  }
}
