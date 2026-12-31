import 'package:shared/widgets/widgets.dart';

import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/lessons.dart';
import 'package:lelexue_chemistry/learn/learn_progress.dart';
import 'package:lelexue_chemistry/scoring/chemistry_scoring.dart';
import 'package:lelexue_chemistry/scoring/progress_repository.dart';
import 'package:shared/core/core.dart';
import 'package:shared/progress/progress_store.dart';

/// 预置进度：第 1～7 单元题目里出现的知识点全部达到 1★ 和 2★，
/// 所有单元和星级题组都已开放。供直接测试后面单元入口的用例使用（全面自评 2026-12-13 起入口按单元顺序开放）。
Future<ProgressStorage> unlockedStorage(UserId userId) async {
  // 上一个用例没读完的资源会留在 rootBundle 的缓存里，本用例再读会一直等，先清掉。
  rootBundle.clear();
  final scoring = ChemistryScoring(userId: userId);
  final points = <String>{};
  for (var n = 1; n <= 7; n++) {
    final f = File('assets/rj/g9a/data/chemistry_unit${n}_questions.json');
    if (!f.existsSync()) continue;
    final root = jsonDecode(f.readAsStringSync()) as Map<String, dynamic>;
    for (final set in root['sets'] as List) {
      for (final q in (set as Map<String, dynamic>)['questions'] as List) {
        points.add((q as Map<String, dynamic>)['knowledgePointId'] as String);
      }
    }
  }
  // 按课补题里的知识点（如第二单元课题 1 的空气组成）也要达到 1★、2★。
  final lq = File('assets/rj/g9a/data/chemistry_lesson_questions.json');
  if (lq.existsSync()) {
    final root = jsonDecode(lq.readAsStringSync()) as Map<String, dynamic>;
    for (final q in root['questions'] as List) {
      points.add((q as Map<String, dynamic>)['knowledgePointId'] as String);
    }
  }
  final at = DateTime.utc(2026, 12, 1);
  for (final kp in points) {
    for (final level in [1, 2]) {
      for (var i = 0; i < ChemistryScoring.minAttempts; i++) {
        scoring.recordAnswer(
          knowledgePointId: kp,
          level: level,
          correct: true,
          answeredAt: at,
          questionId: '$kp-$level-$i',
        );
      }
    }
  }
  scoring.drainPendingMastery();
  final storage = InMemoryProgressStorage();
  await ChemistryProgressRepository(
    storage: storage,
    userId: userId,
  ).save(scoring);
  // 先学后练（C-IN-12）：已有学习数据的课视为学过，直接测练习入口的用例不被学习门拦住。
  final learn = LearnProgress(storage: storage, userId: userId);
  for (final lesson in chemistryLessons) {
    await learn.markLearned(lesson.id);
  }
  return storage;
}

/// 入口是可滚动列表，后面单元的按钮要滚到可见才会构建。
Future<void> scrollToEntry(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    300,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
}

/// 等入口的数据读完（真实异步），再把 [finder] 滚到可见。
///
/// 化学入口现在是 科目页 → 单元页 → 课页 三级（共用模板）：[finder] 不在当前页时，
/// 自动从科目页进到对应的单元页、课页去找（key 里带 `chem-lesson-uXX.yy` 的按课 id 直达，
/// 其余的逐单元、逐课找）。找到后停在找到它的那一页。
Future<void> findInEntry(WidgetTester tester, Finder finder) async {
  await _waitLoaded(tester);
  if (await _scrollFind(tester, finder, 8)) {
    await tester.ensureVisible(finder.first);
    await tester.pumpAndSettle();
    return;
  }
  // 不在当前页：先退回科目页，再逐级往里找。
  await _backToSubjectPage(tester);
  if (await _scrollFind(tester, finder, 8)) {
    await tester.ensureVisible(finder.first);
    await tester.pumpAndSettle();
    return;
  }
  final m = RegExp(r'chem-lesson-(u(\d+)\.[a-z0-9]+)').firstMatch(
    finder.toString(),
  );
  final units = m != null
      ? [int.parse(m.group(2)!)]
      : [for (var u = 1; u <= 7; u++) u];
  for (final u in units) {
    if (find.byKey(Key('chem-unit-$u')).evaluate().isEmpty) continue;
    await _scrollFind(tester, find.byKey(Key('chem-unit-$u')), 40);
    await tester.ensureVisible(find.byKey(Key('chem-unit-$u')).first);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(Key('chem-unit-$u')).first, warnIfMissed: false);
    await tester.pumpAndSettle();
    await _waitLoaded(tester);
    final ids = m != null
        ? [m.group(1)!]
        : [
            for (final k in find
                .byWidgetPredicate((w) {
                  final key = w.key;
                  return key is ValueKey<String> &&
                      RegExp(r'^chem-lesson-u\d+\.[a-z0-9]+$')
                          .hasMatch(key.value);
                })
                .evaluate()
                .map((e) => (e.widget.key as ValueKey<String>).value))
              k.substring('chem-lesson-'.length),
          ];
    if (await _scrollFind(tester, finder, 8)) {
      await tester.ensureVisible(finder.first);
      await tester.pumpAndSettle();
      return;
    }
    await _toTop(tester);
    for (final id in ids) {
      final tile = find.byKey(Key('chem-lesson-$id'));
      if (!await _scrollFind(tester, tile, 20)) {
        await _toTop(tester);
        continue;
      }
      await tester.ensureVisible(tile.first);
      await tester.pumpAndSettle();
      await _tapTile(tester, tile);
      if (await _scrollFind(tester, finder, 30)) {
        await tester.ensureVisible(finder.first);
        await tester.pumpAndSettle();
        return;
      }
      // 课页默认把多出来的入口折叠在「更多练习」「更多练一练」里：展开后再找。
      if (await _expandUntilFound(tester, finder)) {
        await tester.ensureVisible(finder.first);
        await tester.pumpAndSettle();
        return;
      }
      await _back(tester);
      await tester.pumpAndSettle();
    }
    await _back(tester);
    await tester.pumpAndSettle();
  }
  // 找不到：交给调用方的 expect 报错。
}

Future<void> _waitLoaded(WidgetTester tester) async {
  for (var i = 0; i < 60; i++) {
    if (find.byType(Scrollable).evaluate().isNotEmpty &&
        find.byType(LxSkeleton).evaluate().isEmpty) {
      break;
    }
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 30)),
    );
    await tester.pump(const Duration(milliseconds: 50));
  }
}

Future<void> _backToSubjectPage(WidgetTester tester) async {
  for (var i = 0; i < 3; i++) {
    final deeper = find
        .byWidgetPredicate((w) {
          final k = w.key;
          return k is ValueKey<String> &&
              (k.value.startsWith('chem-unit-page-') ||
                  k.value.startsWith('chem-lesson-page-'));
        })
        .evaluate()
        .isNotEmpty;
    if (!deeper) return;
    await _back(tester);
    await tester.pumpAndSettle();
  }
}

/// 在当前页滚着找 [finder]（沿途展开「更多练习」）；[tries] 次内找到返回 true。
Future<bool> _scrollFind(WidgetTester tester, Finder finder, int tries) async {
  final scrollables = find.byWidgetPredicate(
    (w) => w is Scrollable && w.axis == Axis.vertical,
  );
  for (var i = 0; i < tries && finder.evaluate().isEmpty; i++) {
    if (scrollables.evaluate().isEmpty) break;
    await tester.drag(scrollables.last, const Offset(0, -200));
    await tester.pumpAndSettle();
  }
  return finder.evaluate().isNotEmpty;
}

/// 点当前页顶栏的返回箭头。
Future<void> _back(WidgetTester tester) async {
  await tester.tap(find.byIcon(Icons.arrow_back_rounded).last);
  await tester.pumpAndSettle();
}

Future<void> _toTop(WidgetTester tester) async {
  final sc = find.byType(Scrollable);
  if (sc.evaluate().isEmpty) return;
  await tester.drag(sc.last, const Offset(0, 6000));
  await tester.pumpAndSettle();
}

/// 逐层展开课页上的折叠入口（「更多练习（n）」→「更多练一练（n）」），每展开一层就找一次；
/// 找到就停（不多展开）。
Future<bool> _expandUntilFound(WidgetTester tester, Finder finder) async {
  for (var round = 0; round < 6; round++) {
    var any = false;
    for (final label in const ['更多练习（', '更多练一练（']) {
      final f = find.textContaining(label);
      if (f.evaluate().isEmpty && !await _scrollFind(tester, f, 20)) continue;
      await tester.ensureVisible(f.first);
      await tester.tap(f.first, warnIfMissed: false);
      await tester.pumpAndSettle();
      any = true;
      if (await _scrollFind(tester, finder, 30)) return true;
    }
    if (!any) break;
  }
  return false;
}

/// 进到某一课的课页（先在单元页找到课卡再点开）。
Future<void> openLessonPage(WidgetTester tester, String lessonId) async {
  final tile = find.byKey(Key('chem-lesson-$lessonId'));
  await findInEntry(tester, tile);
  await tester.ensureVisible(tile.first);
  await tester.pumpAndSettle();
  await _tapTile(tester, tile);
}

/// 点课卡左上角（课图处）：课卡中部有「学/练/闯」灯的点击热区，点中间会直接进某一步。
Future<void> _tapTile(WidgetTester tester, Finder tile) async {
  final r = tester.getRect(tile.first);
  await tester.tapAt(r.topLeft + const Offset(14, 14));
  await tester.pumpAndSettle();
  // 课页的玩法列表依赖异步读取的题库：等读完再找，免得列表中途变短。
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 500)),
  );
  await tester.pumpAndSettle();
}

/// 「学/练/闯」灯：亮是实心灯泡，没亮是空心灯泡（灯旁只写「学」「练」「闯」，不再写「未亮」）。
Finder lightOn(String lessonId, String key) => find.descendant(
  of: find.byKey(Key('chem-lesson-$lessonId-light-$key')),
  matching: find.byIcon(Icons.lightbulb_rounded),
);

Finder lightOff(String lessonId, String key) => find.descendant(
  of: find.byKey(Key('chem-lesson-$lessonId-light-$key')),
  matching: find.byIcon(Icons.lightbulb_outline_rounded),
);
