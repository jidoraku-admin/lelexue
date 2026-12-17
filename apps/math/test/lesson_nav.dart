// 测试辅助（MA-43-c）：入口改为 单元 → 课 → 步骤后，进入某课某步骤的点击序列，
// 以及题目与搭建数据直接从磁盘读取的测试入口。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/angle_page.dart';
import 'package:lelexue_math/build/build_page.dart';
import 'package:lelexue_math/build/fraction_page.dart';
import 'package:lelexue_math/build/length_page.dart';
import 'package:lelexue_math/build/occlusion_page.dart';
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
  await tester.tap(find.byKey(Key('math-lesson-$unitNo-$lessonNo')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(Key('lesson-step-$step')));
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
}) {
  Future<String> Function() file(String path) =>
      () async => File(path).readAsStringSync();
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
            : File(f).readAsStringSync()),
    loadBuildSource: file(buildItemsAssetPath),
    loadOcclusionSource: file(occlusionItemsAssetPath),
    loadLengthSource: file(lengthItemsAssetPath),
    loadFractionSource: file(fractionItemsAssetPath),
    loadAngleSource: file(angleItemsAssetPath),
    playIsland1Intro: playIsland1Intro,
    playIsland2Unlock: playIsland2Unlock,
    unlockAllLessons: unlockAllLessons,
  );
}
