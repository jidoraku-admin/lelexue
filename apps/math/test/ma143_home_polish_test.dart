// MA-143：首页副标题一致、继续学习落点、角卡槽名不折行、结算休息提示不压卡、题干措辞。
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/angle_judge.dart';
import 'package:lelexue_math/build/angle_page.dart';
import 'package:lelexue_math/build/math_settlement.dart';
import 'package:lelexue_math/catalog/math_catalog.dart';
import 'package:lelexue_math/mastery/mastery_tracker.dart';
import 'package:lelexue_math/progress/math_progress.dart';
import 'package:lelexue_math/progress/progress_scope.dart';
import 'package:lelexue_math/xp/xp_ledger.dart';
import 'package:shared/progress/progress_store.dart';
import 'package:lelexue_math/units/unit_manifest.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/widgets/widgets.dart';

import 'lesson_nav.dart';

Map<String, dynamic> _json(String f) =>
    jsonDecode(File('assets/pep/g3a/data/$f').readAsStringSync());

void main() {
  testWidgets('首页：新用户继续学习落第 1 单元；已开放单元副标题都带知识点与题数', (t) async {
    t.view.physicalSize = const Size(390, 4000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        home: mathEntryForTest(
          userId: UserId('ma143'),
          playIsland1Intro: false,
          unlockAllLessons: true,
        ),
      ),
    );
    await t.pumpAndSettle();
    final banner = find.byKey(const Key('math-banner'));
    final bannerText = t
        .widgetList<Text>(
          find.descendant(of: banner, matching: find.byType(Text)),
        )
        .map((x) => x.data ?? '')
        .join('|');
    expect(bannerText, contains(unitSpecFor(1)!.entryText.split('（').first.trim()));
    expect(bannerText, isNot(contains(unitSpecFor(7)!.entryText.split('（').first.trim())));
    // 等级 1 时只有第 1 单元开放，其余写升级条件；开放的单元与第 1 单元格式一致。
    for (final u in mathUnitManifest) {
      expect(u.entryText, matches(r'（\d+ 个知识点，\d+ 题）'), reason: '${u.unitNo}');
    }
    expect(find.textContaining('升到'), findsWidgets);
  });

  testWidgets('等级 9：第 2、3 单元已开放，标题与第 1 单元一样带知识点与题数', (t) async {
    t.view.physicalSize = const Size(390, 4000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final storage = InMemoryProgressStorage();
    final user = UserId('ma143b');
    final scope = MathCatalogRegistry.isInstalled
        ? MathProgressScope(
            edition: MathCatalogRegistry.current.edition,
            volume: MathCatalogRegistry.current.volume,
          )
        : const MathProgressScope.legacy();
    await MathProgressRepository(
      storage,
      userId: user,
      scope: scope,
    ).save(XpLedger.restore(xp: 240, awarded: const []));
    await t.pumpWidget(
      MaterialApp(
        home: mathEntryForTest(
          userId: user,
          storage: storage,
          playIsland1Intro: false,
        ),
      ),
    );
    await t.pumpAndSettle();
    for (final n in [1, 2, 3]) {
      expect(
        find.text(unitSpecFor(n)!.entryText.split('（').first.trim()),
        findsWidgets,
        reason: '$n',
      );
    }
    expect(find.textContaining('升到'), findsWidgets);
  });

  testWidgets('角卡拼搭：槽内「半直角卡」不折行', (t) async {
    t.view.physicalSize = const Size(390, 1200);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final items = parseAngleItems(
      File('assets/pep/g3a/data/math-g3-unit05-build-items.json')
          .readAsStringSync(),
    );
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
    await t.pump();
    final half = find.byKey(const ValueKey('part-h-0'));
    expect(half, findsOneWidget);
    await t.tap(half);
    await t.pump();
    await t.tap(find.byKey(const ValueKey('slot-s0')));
    await t.pump();
    final label = find.descendant(
      of: find.byKey(const ValueKey('slot-s0')),
      matching: find.text('半直角卡'),
    );
    expect(label, findsOneWidget);
    expect(t.getSize(label).height, lessThan(24)); // 一行
    expect(
      t.getSize(find.byKey(const ValueKey('slot-s0'))).width,
      greaterThanOrEqualTo(90),
    );
  });

  testWidgets('结算页：休息提示在「学到了什么」列表之外，不压最后一张卡', (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: mathSettlement(
            prefix: 't',
            tracker: MasteryTracker(),
            firstTryCorrect: 2,
            total: 3,
            learned: [
              for (var i = 0; i < 10; i++)
                SettlementLearnedItem(title: '题$i', explanation: '提示$i'),
            ],
          ),
        ),
      ),
    );
    final panel = t.getRect(find.byType(SettlementPanel));
    final tip = t.getRect(find.byKey(const Key('math-rest-tip')));
    expect(tip.top, greaterThanOrEqualTo(panel.bottom));
  });

  test('2 单元 e004、e016 题干通顺', () {
    final items = (_json('math-g3-unit02-expr-items.json')['items'] as List)
        .cast<Map<String, dynamic>>();
    final e004 = items.firstWhere((e) => e['id'].toString().endsWith('e004'));
    final e016 = items.firstWhere((e) => e['id'].toString().endsWith('e016'));
    expect(e004['prompt'], isNot(contains('再放回')));
    expect(e004['prompt'], contains('每人还剩几个'));
    expect(e016['prompt'], isNot(contains('份数')));
    expect(e016['prompt'], contains('现在有几个球'));
  });

  test('6 单元凑数框选：提示说明格子里的数是几个 1/5', () {
    final items = (_json('math-g3-unit06-sum-pick-items.json')['items'] as List)
        .cast<Map<String, dynamic>>();
    for (final it in items) {
      expect(it['prompt'], isNot(contains('数字是几个五分之一')));
    }
    expect(items.first['prompt'], contains('每个数表示有几个 1/5'));
  });
}
