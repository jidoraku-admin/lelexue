// 测试辅助（MA-43-c）：入口改为 单元 → 课 → 步骤后，进入某课某步骤的点击序列，
// 以及题目与搭建数据直接从磁盘读取的测试入口。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/entry.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/progress/progress_store.dart';

/// 在单元页（课列表）点第 [lessonNo] 课，再点该课的 [step] 步骤（默认基础练习）。
Future<void> enterLessonStep(
  WidgetTester tester,
  int unitNo,
  int lessonNo, {
  String step = 'observe',
}) async {
  await tapVisible(tester, find.byKey(Key('math-lesson-$unitNo-$lessonNo')));
  await tapVisible(tester, find.byKey(Key('lesson-step-$step')));
}

/// 单元页、课页顶上有横幅，卡片可能在首屏之外：先滚到可见再点。
Future<void> tapVisible(WidgetTester tester, Finder f) async {
  if (f.evaluate().isEmpty) {
    await tester.scrollUntilVisible(f, 200, scrollable: find.byType(Scrollable).first);
  } else {
    await tester.ensureVisible(f);
  }
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pumpAndSettle();
}

/// 测试用入口：题目与搭建数据都从磁盘直接读取（不经 rootBundle 的真实 IO，避免依赖事件循环时序）。
MathEntry mathEntryForTest({
  required UserId userId,
  VoidCallback? onExit,
  ProgressStorage? storage,
  Future<String> Function()? loadUnit01Source,
  bool playIsland1Intro = true,
  bool playIsland2Unlock = true,
  bool unlockAllLessons = true,
  Map<String, String> extraAssets = const {},
  String? fixtureRoot,
}) {
  return MathEntry(
    userId: userId,
    onExit: onExit ?? () {},
    storage: storage,
    loadUnit01Source: loadUnit01Source,
    loadAsset: (f) async =>
        extraAssets[f] ??
        // 旧练习测试不走「先学后练」：学习数据默认置空，需要时用 extraAssets 注入。
        (f.startsWith('assets/pep/g3a/learn/')
            ? '{"lessons":[]}'
            : _readFile(f, fixtureRoot)),
    playIsland1Intro: playIsland1Intro,
    playIsland2Unlock: playIsland2Unlock,
    unlockAllLessons: unlockAllLessons,
  );
}

/// 先读 [fixtureRoot] 下的假册文件，没有再读真实资源。
String _readFile(String f, String? fixtureRoot) {
  if (fixtureRoot != null) {
    final x = File('$fixtureRoot$f');
    if (x.existsSync()) return x.readAsStringSync();
  }
  return File(f).readAsStringSync();
}
