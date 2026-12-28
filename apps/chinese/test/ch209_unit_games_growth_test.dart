import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/domain/chinese_growth.dart';
import 'package:lelexue_chinese/domain/chinese_progress.dart';
import 'package:lelexue_chinese/domain/knowledge_map.dart';
import 'package:lelexue_chinese/domain/mastery.dart';
import 'package:lelexue_chinese/domain/textbook_toc.dart';
import 'package:lelexue_chinese/domain/unit_data.dart';
import 'package:lelexue_chinese/domain/word_chain_session.dart';
import 'package:lelexue_chinese/entry.dart';
import 'package:lelexue_chinese/ui/dictation_page.dart';
import 'package:lelexue_chinese/ui/spot_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/user_id.dart';
import 'package:shared/progress/progress_store.dart';

import 'volume_paths.dart';

// CH-209（总监中事决定）：文字找茬、听写等单元级玩法不点亮某一课的练灯，但作答计入成长。
Map<String, dynamic> _json(String path) =>
    jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;

void main() {
  test('三类单元级玩法的兜底知识点互不相同，且不占用原步骤编号', () {
    const m = ChineseKnowledgeMap.empty();
    final ids = {
      for (final s in ['spot', 'dictation', 'link']) m.kpFor(1, s, 'x'),
    };
    expect(ids.length, 3);
    expect(m.kpFor(1, 'reading', 'x'), endsWith('k906'));
    expect(m.kpFor(1, 'spot', 'x'), endsWith('k907'));
  });

  testWidgets('单元级玩法作答：经验写入成长，课练灯不亮', (t) async {
    await t.binding.setSurfaceSize(const Size(900, 2400));
    addTearDown(() => t.binding.setSurfaceSize(null));
    final toc = TextbookToc.fromJson(_json('$testVolumeDir/toc.json'));
    ChineseUnitData unit(int n) =>
        ChineseUnitData.fromJson(_json('$testVolumeDir/chinese-unit$n.json'));
    final chain = parseWordChainRounds(
      _json('$testVolumeDir/chinese-unit1-wordchain-items.json'),
    );
    final storage = InMemoryProgressStorage();
    final external = <String>[];
    await t.pumpWidget(
      MaterialApp(
        home: ChineseEntry(
          userId: UserId('ch209-u'),
          tocLoader: () async => toc,
          onExit: () {},
          loader: () async => unit(1),
          onAnswer: (a) => external.add(a.itemId),
          storyLoader: (_) async => throw UnimplementedError(),
          wordChainLoader: () async => chain,
          masteryLoader: () async => ChineseMastery.fromJson(
            _json('mastery-rules/chinese.json'),
            _json('mastery-rules/chinese-xp.json'),
          ),
          unitLoader: (n) async => unit(n),
          unitWordChainLoader: (n) async => chain,
          storage: storage,
          unlockAll: true,
        ),
      ),
    );
    await t.pumpAndSettle();
    await t.runAsync(() => Future<void>.delayed(const Duration(seconds: 1)));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('lesson-1')));
    await t.pumpAndSettle();

    Future<int> xp() async {
      final g = await t.runAsync(
        () => ChineseGrowthRepository(
          storage,
          userId: UserId('ch209-u'),
        ).load(),
      );
      return g?.totalXp ?? 0;
    }

    expect(await xp(), 0);

    // 听写：第一次就写对，记入成长。
    final d = find.byKey(const ValueKey('step-dictation'));
    await t.scrollUntilVisible(
      d,
      300,
      scrollable: find.byType(Scrollable).last,
    );
    await t.tap(d);
    await t.pumpAndSettle();
    expect(find.byType(DictationPage), findsOneWidget);
    for (var i = 0; i < 5; i++) {
      await t.tap(find.byKey(const ValueKey('dictation-to-write')));
      await t.pump();
      await t.tap(find.byKey(const ValueKey('dictation-written')));
      await t.pump();
      await t.tap(find.byKey(const ValueKey('dictation-right')));
      await t.pump();
    }
    final afterDictation = await xp();
    expect(afterDictation, greaterThan(0));
    t.state<NavigatorState>(find.byType(Navigator).last).pop();
    await t.pumpAndSettle();

    // 文字找茬：改对一处错字，记入成长，并仍交给外部回调。
    final f = find.byKey(const ValueKey('lesson-spot-entry'));
    await t.scrollUntilVisible(
      f,
      300,
      scrollable: find.byType(Scrollable).last,
    );
    await t.tap(f);
    await t.pumpAndSettle();
    final page = t.widget<SpotPage>(find.byType(SpotPage));
    final err = page.passages.first.errors.first;
    await t.tap(find.byKey(ValueKey('spot-char-${err.at}')));
    await t.pump();
    await t.tap(find.byKey(ValueKey('spot-opt-${err.right}')));
    await t.pump();
    expect(external, isNotEmpty);
    // 一次作答还不到 1★ 门槛，但作答已记入「找茬」知识点（按掌握规则累计星级）。
    final g = await t.runAsync(
      () => ChineseGrowthRepository(
        storage,
        userId: UserId('ch209-u'),
      ).load(),
    );
    final spotKp = g!.states.entries.where((e) => e.key.endsWith('.k907'));
    expect(spotKp, isNotEmpty);
    expect(spotKp.first.value.answers, isNotEmpty);
    t.state<NavigatorState>(find.byType(Navigator).last).pop();
    await t.pumpAndSettle();

    // 灯口径不变：没有任何课步骤被记为完成。
    final done = await t.runAsync(
      () => ChineseProgressRepository(
        storage,
        userId: UserId('ch209-u'),
      ).load(1),
    );
    expect(done?.completedSteps.where((s) => s.startsWith('lesson')), isEmpty);
  });
}
