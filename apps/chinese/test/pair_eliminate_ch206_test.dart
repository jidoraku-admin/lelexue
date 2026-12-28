// CH-206：第一单元各课配对消除（分组 5）在 360×640 下点选逐组走到结算。
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/domain/unit_data.dart';
import 'package:lelexue_chinese/ui/pair_eliminate_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart' show SettlementPanel;

import 'volume_paths.dart';

void main() {
  final all = ChineseUnitData.fromJson(
    jsonDecode(File('$testVolumeDir/chinese-unit1.json').readAsStringSync())
        as Map<String, dynamic>,
  );
  for (final lesson in all.lessonNos) {
    testWidgets('第一单元第 $lesson 课：点选逐组走到结算（360×640）', (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final d = all.forLesson(lesson);
      final pairs = d.matchPairs;
      if (pairs.isEmpty) return;
      var done = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: PairEliminatePage(
            mode: PairMode.pinyin,
            matchConfig: buildMatchConfig(d, (_) {}),
            groupSize: 5,
            onComplete: () => done++,
          ),
        ),
      );
      for (final p in pairs) {
        final next = find.byKey(const ValueKey('pair-next-group'));
        if (next.evaluate().isNotEmpty) {
          await tester.ensureVisible(next);
          await tester.tap(next);
          await tester.pumpAndSettle();
        }
        final l = find.byKey(ValueKey('pair-pick-${p.id}'));
        if (l.evaluate().isEmpty) continue;
        await tester.ensureVisible(l);
        await tester.tap(l);
        await tester.pump();
        final r = find.byKey(ValueKey('pair-tap-${p.id}'));
        await tester.ensureVisible(r);
        await tester.tap(r);
        await tester.pump();
      }
      expect(
        find.byType(SettlementPanel),
        findsOneWidget,
        reason: '共 ${pairs.length} 对',
      );
      expect(done, 1);
    });
  }

  testWidgets('配对棋盘内容超出窗口时显示「往下滑，还有」，滑到底后消失', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final d = all.forLesson(all.lessonNos.first);
    await tester.pumpWidget(
      MaterialApp(
        home: PairEliminatePage(
          mode: PairMode.pinyin,
          matchConfig: buildMatchConfig(d, (_) {}),
          groupSize: 10,
          onComplete: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    final hint = find.byKey(const ValueKey('pair-scroll-hint'));
    expect(hint, findsOneWidget);
    await tester.drag(
      find.byType(SingleChildScrollView).first,
      const Offset(0, -2000),
    );
    await tester.pumpAndSettle();
    expect(hint, findsNothing);
  });
}
