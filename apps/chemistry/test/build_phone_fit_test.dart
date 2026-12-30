// C-IN-320：手机 360×640 下，装配板的槽和零件池要能同屏（扣掉顶部固定条约 110px），
// 否则手指拖不到。B2-2 原先零件池排到 y=760，只能点选。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/build_loader.dart';
import 'package:lelexue_chemistry/content/build_run_model.dart';
import 'package:lelexue_chemistry/scoring/chemistry_scoring.dart';
import 'package:lelexue_chemistry/slices/f01_build/build_page.dart';
import 'package:lelexue_chemistry/slices/f01_build/build_run_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';

String _file(String p) => File('assets/rj/g9a/data/$p').readAsStringSync();

void main() {
  testWidgets('手机 360×640：全部搭建题的槽与零件池放得进同一屏', (t) async {
    t.view.physicalSize = const Size(360, 640);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final specs = parseBuildRunSpecs(_file('chemistry_build_run.json'));
    final qs = <BuildQuestion>[];
    for (final f
        in Directory('assets/rj/g9a/data')
            .listSync()
            .whereType<File>()
            .where((f) => f.path.endsWith('_build.json'))) {
      try {
        qs.addAll(parseBuildQuestions(f.readAsStringSync()));
      } catch (_) {} // 化合价积木等格式不同的文件由各自的页面测试覆盖
    }
    expect(qs.length, greaterThan(10));
    for (final q in qs) {
      final run = specs[buildRunKey(q)];
      final s = ChemistryScoring(userId: UserId('u'));
      await t.pumpWidget(
        MaterialApp(
          home: run != null
              ? BuildRunPage(
                  key: ValueKey(q.title),
                  scoring: s,
                  question: q,
                  run: run,
                )
              : BuildPage(key: ValueKey(q.title), scoring: s, question: q),
        ),
      );
      await t.pump();
      if (find.text('我读完了').evaluate().isNotEmpty) {
        await t.tap(find.text('我读完了'));
        await t.pump();
      }
      // 每对「该放的零件 → 槽」都要能同屏；零件放好后会离开零件池，
      // 所以放之前先按初始布局量。
      var worst = 0.0;
      String? worstPair;
      for (final en in q.solution.entries) {
        final slot = find.byKey(ValueKey('slot-${en.key}'));
        final part = find.byKey(ValueKey('part-${en.value}'));
        if (part.evaluate().isEmpty) continue;
        final a = t.getRect(slot), b = t.getRect(part);
        final span =
            (a.bottom > b.bottom ? a.bottom : b.bottom) -
            (a.top < b.top ? a.top : b.top);
        if (span > worst) {
          worst = span;
          worstPair = '${en.value}→${en.key}';
        }
      }
      expect(
        worst,
        lessThanOrEqualTo(640 - 110),
        reason: '${q.title}：$worstPair 相距 ${worst.round()}，超过一屏',
      );
    }
  });
}
