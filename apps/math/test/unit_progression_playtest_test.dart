import 'back_helper.dart';

import 'package:lelexue_math/unit01/unit01_loader.dart';

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/entry.dart';
import 'package:lelexue_math/unit01/items_loader.dart';
import 'package:lelexue_math/unit01/judge.dart';
import 'package:lelexue_math/units/unit_manifest.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'lesson_nav.dart' show tapVisible;

// 全面自评（0053 第 2 条）脚本化试玩（非真人，0069）：
// 从数学入口开始，按默认设置（过场、概念动画、升级特效全部开启，一出现就跳过），
// 全对学生走完第 1 单元 → 应用挑战（2★）→ 进入已开放的第 2 岛并作答到结算。
// 记录见 apps/math/docs/selfassessment-full-2026-12-13.md。

String _read(String path) => File(path).readAsStringSync();

final Map<String, Unit01Item> _byPrompt = {
  for (final u in mathUnitManifest)
    for (final f in [u.dataFile, u.applyDataFile])
      if (f != null)
        for (final i in parseUnit01Items(
          _read(f),
          allowedGames: u.allowedGames,
        ))
          i.prompt: i,
};

const _skips = [
  'island1-intro-skip',
  'concept-skip',
  'unit-concept-skip',
  'levelup-skip',
  'island2-unlock-skip',
];

class _Run {
  _Run(this.tester);
  final WidgetTester tester;
  int answered = 0;

  bool has(String key) => find.byKey(Key(key)).evaluate().isNotEmpty;

  /// 跳过所有动画、全部答对，直到出现 [doneKey]。
  Future<void> playUntil(String doneKey) async {
    for (var guard = 0; guard < 400; guard++) {
      await tester.pumpAndSettle();
      if (has(doneKey)) return;
      if (has('apply-next-round')) {
        // MA-302：应用挑战分局，局间点「下一局」。
        await tester.tap(find.byKey(const Key('apply-next-round')));
        continue;
      }
      final skip = _skips.where(has).firstOrNull;
      if (skip != null) {
        await tester.tap(find.byKey(Key(skip)));
        continue;
      }
      if (has('prompt')) {
        final prompt = tester
            .widget<Text>(find.byKey(const Key('prompt')))
            .data!;
        final item = _byPrompt[prompt]!;
        await tester.tap(find.byKey(Key('option-${item.answer}')));
        await tester.pumpAndSettle();
        expect(judgeChoice(item, item.answer), isTrue);
        // 升级特效可能压在作答页上，先跳过再点下一题。
        for (final k in ['levelup-skip', 'island2-unlock-skip']) {
          if (has(k)) {
            await tester.tap(find.byKey(Key(k)));
            await tester.pumpAndSettle();
          }
        }
        await tapNext(tester);
        answered++;
        continue;
      }
      await tester.pump(const Duration(milliseconds: 500));
    }
    fail('没有走到 $doneKey');
  }

  /// MA-43-c：做完一课的基础练习（和可选的应用挑战），回到课列表。
  Future<void> playLesson(int unit, int lesson, {bool apply = false}) async {
    await tapVisible(tester, find.byKey(Key('math-lesson-$unit-$lesson')));
    await tester.pumpAndSettle();
    await tapVisible(tester, find.byKey(const Key('lesson-step-observe')));
    await playUntil('summary');
    await goBack(tester); // 步骤页
    await tester.pumpAndSettle();
    if (apply) {
      await tapVisible(tester, find.byKey(const Key('lesson-step-apply')));
      await playUntil('apply-summary');
      await goBack(tester);
      await tester.pumpAndSettle();
    }
    await goBack(tester); // 课列表
    await tester.pumpAndSettle();
  }

  String level() =>
      tester.widget<Text>(find.byKey(const Key('math-level'))).data!;
}

void main() {
  mathAutoAdvanceDelay = null; // 测试手动点「下一题」（MA-46-b）
  mathGroupSize = null; // 测试一次做完全部题（MA-46-b 分组）
  testWidgets('全对学生：第 1 单元 → 应用挑战 2★ → 第 2 岛可进入并作答到结算', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: MathEntry(
          userId: UserId('playtest-progression'),
          onExit: () {},
          loadUnit01Source: () async => _read(unitSpecFor(1)!.dataFile!),
          loadAsset: (f) async => f.startsWith('assets/pep/g3a/learn/')
              ? '{"lessons":[]}'
              : _read(f),
        ),
      ),
    );
    final run = _Run(tester);
    await tester.pumpAndSettle();
    expect(run.level(), '等级 1｜经验 0');

    // 第 1 单元按课：3 课，每课先基础练习（1★）再应用挑战（2★）。
    await tester.tap(find.byKey(const Key('math-unit01')));
    await tester.pumpAndSettle();
    for (final lesson in [1, 2, 3]) {
      await run.playLesson(1, lesson, apply: true);
    }
    expect(run.answered, 20 + 24);
    await goBack(tester);
    await tester.pumpAndSettle();
    final afterUnit1 = run.level();
    debugPrint('[playtest] 第 1 单元 1★+2★ 后：$afterUnit1');
    // 4 个知识点 1★（各 10）+ 2★（各 15）= 100 经验，等级 4。
    expect(run.level(), '等级 4｜经验 100');
    expect(find.textContaining('第二单元 混合运算'), findsOneWidget);

    // 第 2 岛已开放：直接进入关卡，不再是「敬请期待」
    await tester.scrollUntilVisible(
      find.byKey(const Key('math-island-2')),
      100,
    );
    await tester.tap(find.byKey(const Key('math-island-2')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('island-hint')), findsNothing);
    final before = run.answered;
    for (final lesson in [1, 2, 3]) {
      await run.playLesson(2, lesson);
    }
    final unit2 = run.answered - before;
    debugPrint('[playtest] 第 2 单元作答 $unit2 题');
    expect(unit2, greaterThan(0));
    await goBack(tester);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.byKey(const Key('math-level')), -100);
    debugPrint('[playtest] 第 2 单元后：${run.level()}');
    expect(run.level(), isNot(afterUnit1));
  });

  testWidgets('未开放的岛仍显示锁定页', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: MathEntry(
          userId: UserId('playtest-locked'),
          onExit: () {},
          loadAsset: (f) async => f.startsWith('assets/pep/g3a/learn/')
              ? '{"lessons":[]}'
              : _read(f),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('math-island-2')),
      100,
    );
    await tester.tap(find.byKey(const Key('math-island-2')));
    await tester.pumpAndSettle();
    expect(find.text('升到 2 级开放。当前等级 1。'), findsOneWidget);
  });
}
