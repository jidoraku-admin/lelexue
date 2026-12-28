import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/domain/mastery.dart';
import 'package:lelexue_chinese/domain/word_chain_session.dart';

import 'volume_paths.dart';

import 'package:lelexue_chinese/domain/chinese_growth.dart';
import 'package:lelexue_chinese/domain/chinese_progress.dart';
import 'package:lelexue_chinese/domain/lesson_progress.dart';
import 'package:lelexue_chinese/domain/unit_data.dart';
import 'package:lelexue_chinese/entry.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/user_id.dart';
import 'package:shared/progress/progress_store.dart';

import 'toc_fixture.dart';

// CH-205：课后题要点做完，本课「练」灯亮（单独成文件：数据经 rootBundle 异步加载）。
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('课后题要点做完：练灯亮，且经验、课进度写入本课键', (t) async {
    await t.runAsync(() async {
      for (final k in [
        'packages/lelexue_chinese/$testVolumeDir/chinese-g3a-after-class-items.json',
        '$testVolumeDir/chinese-g3a-after-class-items.json',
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
          userId: UserId('ch205-ac'),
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
    var attempt = 0;
    while (find.byKey(const ValueKey('session-summary')).evaluate().isEmpty &&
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
      await t.tap(opts.at(attempt++ % opts.evaluate().length));
      await t.pumpAndSettle();
    }
    expect(find.byKey(const ValueKey('session-summary')), findsOneWidget);
    expect(
      lessonPracticeDone({lessonStepKey(1, chineseAfterClassStep)}, 1),
      isTrue,
    );
    expect(
      lessonPracticeDone({lessonStepKey(1, chineseAfterClassStep)}, 2),
      isFalse,
    );
    expect(lessonPracticeDone({'match'}, 1), isFalse);
    final done = await t.runAsync(
      () => ChineseProgressRepository(
        storage,
        userId: UserId('ch205-ac'),
      ).load(1),
    );
    expect(
      done!.completedSteps,
      contains(lessonStepKey(1, chineseAfterClassStep)),
    );
    // 总监决定：做完该步骤即得 1★ 并记经验，hub 据此计已学。
    final g = await t.runAsync(
      () => ChineseGrowthRepository(
        storage,
        userId: UserId('ch205-ac'),
      ).load(),
    );
    expect(g!.states.values.any((s) => s.stars >= 1), isTrue);
    expect(g.totalXp, greaterThan(0));
  });
}
