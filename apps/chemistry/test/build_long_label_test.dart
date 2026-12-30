// 长标签放进槽位不被截断：宽屏与 360 宽都要整段落在槽位内（实测 v25：空气成分占比配对）。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/build_loader.dart';
import 'package:lelexue_chemistry/content/build_run_model.dart';
import 'package:lelexue_chemistry/scoring/chemistry_scoring.dart';
import 'package:lelexue_chemistry/slices/f01_build/build_page.dart';
import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';

const _long = '二氧化碳等其他气体和杂质 约占 0.06%（其中二氧化碳约 0.04%）';

Future<void> _check(WidgetTester t, Size size) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final q = parseBuildQuestions(
    File('assets/rj/g9a/data/chemistry_more_build.json').readAsStringSync(),
  ).firstWhere((b) => buildRunKey(b) == 'B2-3');
  await t.pumpWidget(
    MaterialApp(
      home: BuildPage(
        scoring: ChemistryScoring(userId: UserId('u')),
        question: q,
      ),
    ),
  );
  if (find.text('我读完了').evaluate().isNotEmpty) {
    await t.tap(find.text('我读完了'));
    await t.pump();
  }
  await t.ensureVisible(find.byKey(const ValueKey('part-p7')));
  await t.tap(find.byKey(const ValueKey('part-p7')));
  await t.pump();
  await t.ensureVisible(find.byKey(const ValueKey('slot-sl4')));
  await t.tap(find.byKey(const ValueKey('slot-sl4')));
  await t.pump();
  final slotFinder = find.byKey(const ValueKey('slot-sl4'));
  final slot = t.renderObject<RenderBox>(slotFinder).size; // 布局尺寸（不含缩放）
  final para = t.renderObject<RenderParagraph>(find.descendant(
    of: slotFinder,
    matching: find.text(_long),
  ));
  // 文字实际需要的高度（按当前宽度换行）不得超过槽位高度，否则就是被截断/溢出。
  final need = para.getMaxIntrinsicHeight(para.size.width);
  expect(need, lessThanOrEqualTo(slot.height), reason: '$size 槽位高度不够');
  expect(para.size.width, lessThanOrEqualTo(slot.width), reason: '$size 宽度');
}

void main() {
  testWidgets('空气成分占比配对：长标签在 360 宽的槽内完整可见', (t) => _check(t, const Size(360, 800)));
  testWidgets('空气成分占比配对：长标签在宽屏的槽内完整可见', (t) => _check(t, const Size(1536, 730)));
}
