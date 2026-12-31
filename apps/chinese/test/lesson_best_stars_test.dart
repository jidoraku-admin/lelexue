import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared/widgets/widgets.dart' show settlementStars;
import 'package:lelexue_chinese/domain/mastery.dart';
import 'package:lelexue_chinese/domain/word_chain_session.dart';

import 'volume_paths.dart';

import 'package:lelexue_chinese/domain/unit_data.dart';
import 'package:lelexue_chinese/entry.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/user_id.dart';
import 'package:shared/progress/progress_store.dart';

import 'toc_fixture.dart';

// 课卡星 = 单局最佳星（与结算页同一算法 settlementStars）；重玩得星更低不降。
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('结算得几星，课卡就显示几星；重玩更低不降', (t) async {
    await t.runAsync(() async {
      for (final k in [
        'packages/lelexue_chinese/$testVolumeDir/chinese-after-class-items.json',
        '$testVolumeDir/chinese-after-class-items.json',
      ]) {
        try {
          await rootBundle.loadString(k);
        } catch (_) {}
      }
    });
    await t.binding.setSurfaceSize(const Size(900, 2400));
    addTearDown(() => t.binding.setSurfaceSize(null));
    final toc = testToc();
    final storage = InMemoryProgressStorage();
    Map<String, dynamic> j(String p) =>
        jsonDecode(File(p).readAsStringSync()) as Map<String, dynamic>;
    ChineseUnitData unit(int n) =>
        ChineseUnitData.fromJson(j('$testVolumeDir/chinese-unit$n.json'));
    await t.pumpWidget(
      MaterialApp(
        home: ChineseEntry(
          userId: UserId('best-stars'),
          tocLoader: () async => toc,
          onExit: () {},
          loader: () async => unit(1),
          onAnswer: (_) {},
          storyLoader: (_) async => throw UnimplementedError(),
          wordChainLoader: () async => parseWordChainRounds(
            j('$testVolumeDir/chinese-unit1-wordchain-items.json'),
          ),
          masteryLoader: () async => ChineseMastery.fromJson(
            j('mastery-rules/chinese.json'),
            j('mastery-rules/chinese-xp.json'),
          ),
          unitLoader: (n) async => unit(n),
          unitWordChainLoader: (n) async => parseWordChainRounds(
            j('$testVolumeDir/chinese-unit$n-wordchain-items.json'),
          ),
          storage: storage,
        ),
      ),
    );
    await t.pumpAndSettle();

    int cardStars() {
      final f = find.byKey(
        const ValueKey('lesson-stars-1'),
        skipOffstage: false,
      );
      if (f.evaluate().isEmpty) return 0;
      final txt = t.widget<Text>(f).data ?? '';
      return '★'.allMatches(txt).length;
    }

    Future<void> backToList() async {
      final nav = t.state<NavigatorState>(find.byType(Navigator).first);
      while (nav.canPop()) {
        nav.pop();
        await t.pumpAndSettle();
      }
      final back = find.byKey(const ValueKey('lesson-back'));
      if (back.evaluate().isNotEmpty) {
        await t.tap(back);
        await t.pumpAndSettle();
      }
    }

    Future<void> openAfterClass() async {
      await backToList();
      await t.tap(find.byKey(const ValueKey('lesson-1')));
      await t.pumpAndSettle();
      final f = find.byKey(const ValueKey('step-after-class'));
      for (var i = 0; i < 20 && f.evaluate().isEmpty; i++) {
        await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 200)),
        );
        await t.pump();
      }
      await t.ensureVisible(f);
      await t.tap(f);
      await t.pumpAndSettle();
      final go = find.byKey(const ValueKey('after-class-practice'));
      await t.ensureVisible(go);
      await t.tap(go);
      await t.pumpAndSettle();
    }

    /// 玩到结算页；[pick] 决定第几次点哪个选项。返回结算页上的「一次答对 X / Y 题」折成的星数。
    Future<int> playToSettlement(int Function(int attempt, int n) pick) async {
      var attempt = 0;
      while (find.byKey(const ValueKey('sf-settlement')).evaluate().isEmpty &&
          attempt < 400) {
        final cont = find.byKey(const ValueKey('feedback-continue'));
        if (cont.evaluate().isNotEmpty) {
          await t.tap(cont);
          await t.pumpAndSettle();
          continue;
        }
        final opts = find.byWidgetPredicate(
          (w) =>
              w.key is ValueKey<String> &&
              (w.key! as ValueKey<String>).value.startsWith('sf-option-'),
        );
        final n = opts.evaluate().length;
        if (n == 0) {
          await t.pump(const Duration(milliseconds: 300));
          attempt++;
          continue;
        }
        await t.tap(opts.at(pick(attempt++, n)));
        await t.pumpAndSettle();
      }
      final m = RegExp(r'一次答对 (\d+) / (\d+) 题').firstMatch(
        t
            .widgetList<Text>(find.textContaining('一次答对'))
            .map((e) => e.data ?? '')
            .join(' '),
      )!;
      return settlementStars(int.parse(m.group(1)!), int.parse(m.group(2)!));
    }

    expect(cardStars(), 0);
    await openAfterClass();
    final first = await playToSettlement((a, n) => a < 6 ? 0 : (a + 1) % n);
    await t.tap(find.byKey(const ValueKey('settlement-forward')));
    await t.pumpAndSettle();
    await backToList();
    expect(cardStars(), first, reason: '结算 $first 星，课卡同星');

    // 重玩：换一种点法（得星更低时课卡不降）；课卡不降。
    await openAfterClass();
    final second = await playToSettlement((a, n) => a % n);
    await t.tap(find.byKey(const ValueKey('settlement-forward')));
    await t.pumpAndSettle();
    await backToList();
    debugPrint('[best-stars] 第一局 $first 星，第二局 $second 星，课卡 ${cardStars()}');
    expect(
      cardStars(),
      first > second ? first : second,
      reason: '课卡取各局最高（$first / $second）',
    );
  });
}
