// MA-65：结算页冒烟测试第三批（#4438）。
// 角、分数、方块搭建：用引擎找出判对的摆法并检查，出现「下一题/完成」，
// 进入结算页后 390 与 1280 宽下显示结果、不溢出、不空白。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared/game_kit/engines.dart';
import 'package:shared/widgets/drag_build_view.dart';
import 'package:lelexue_math/build/angle_judge.dart';
import 'package:lelexue_math/build/angle_page.dart';
import 'package:lelexue_math/build/build_judge.dart';
import 'package:lelexue_math/build/build_page.dart';
import 'package:lelexue_math/build/fraction_judge.dart';
import 'package:lelexue_math/build/fraction_page.dart';
import 'package:material_ui/material_ui.dart';

String _data(String name) =>
    File('assets/pep/g3a/data/math-g3-$name.json').readAsStringSync();

/// 在 judge 上做深度受限搜索，找出能判对的摆法并经引擎放好。
bool _solve(DragBuildEngine e) {
  final c = e.config;
  final judge = c.judge;
  if (judge == null) {
    for (final en in (c.solution ?? {}).entries) {
      e.place(en.key, en.value);
    }
    return true;
  }
  final slots = [for (final s in c.slots) s.id];
  Map<String, String>? found;
  void dfs(int i, Map<String, String> cur) {
    if (found != null) return;
    if (cur.isNotEmpty && judge(Map.of(cur)).correct) {
      found = Map.of(cur);
      return;
    }
    if (i >= slots.length || cur.length >= 4) return;
    for (final part in c.parts) {
      if (!c.slots[i].acceptsKind.contains(part.kind)) continue;
      cur[slots[i]] = part.id;
      dfs(i + 1, cur);
      cur.remove(slots[i]);
      if (found != null) return;
    }
    dfs(i + 1, cur);
  }

  dfs(0, {});
  if (found == null) return false;
  for (final en in found!.entries) {
    e.place(en.key, en.value);
  }
  return true;
}

void main() {
  final cases = <String, ({Widget Function() page, String prefix})>{
    '角': (
      page: () => AnglePracticePage(
        items: [parseAngleItems(_data('unit05-build-items')).first],
      ),
      prefix: 'angle',
    ),
    '分数': (
      page: () => FractionPracticePage(
        items: [parseFractionItems(_data('unit06-build-items')).first],
      ),
      prefix: 'fraction',
    ),
    '方块搭建': (
      page: () => BuildPracticePage(
        items: [parseBuildItems(_data('unit01-build-items')).first],
      ),
      prefix: 'build',
    ),
  };

  for (final width in [390.0, 1280.0]) {
    for (final e in cases.entries) {
      testWidgets('${e.key}练习 ${width.toInt()} 宽：玩到结算页并显示结果', (t) async {
        t.view.physicalSize = Size(width, width < 600 ? 844 : 900);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        await t.pumpWidget(MaterialApp(home: Scaffold(body: e.value.page())));
        final p = e.value.prefix;
        final next = find.byKey(Key('$p-next'));
        final view = t.widget<DragBuildView>(find.byType(DragBuildView));
        expect(_solve(view.engine), isTrue, reason: '应能找到判对的摆法');
        view.engine.submit();
        await t.pump();
        expect(next, findsOneWidget, reason: '判对后应出现下一题/完成');
        await t.ensureVisible(next);
        await t.tap(next);
        await t.pump();
        expect(t.takeException(), isNull);
        expect(find.byKey(Key('$p-summary')), findsOneWidget);
        expect(find.textContaining('答对'), findsOneWidget);
      });
    }
  }
}
