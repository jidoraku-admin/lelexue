// MA-132：「继续学习」落点——第一个未学完的单元；单元行都有缩略图（不留空白）。
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/catalog/math_catalog.dart';
import 'package:lelexue_math/learn/learn_state.dart';
import 'package:lelexue_math/progress/math_progress.dart';
import 'package:lelexue_math/progress/progress_scope.dart';
import 'package:lelexue_math/xp/xp_ledger.dart';
import 'package:lelexue_math/units/lesson_manifest.dart';
import 'package:lelexue_math/units/lesson_pages.dart';
import 'package:lelexue_math/units/unit_manifest.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/progress/progress_store.dart';

import 'lesson_nav.dart';

Future<void> _pump(WidgetTester tester, Set<String> learned) async {
  final storage = InMemoryProgressStorage();
  final user = UserId('ma132');
  final scope = MathCatalogRegistry.isInstalled
      ? MathProgressScope(
          edition: MathCatalogRegistry.current.edition,
          volume: MathCatalogRegistry.current.volume,
        )
      : const MathProgressScope.legacy();
  await LearnStateRepository(storage, userId: user, scope: scope).save(learned);
  // 等级 9：前三个单元都已开放；不依赖 LELEXUE_UNLOCK_ALL。
  await MathProgressRepository(storage, userId: user, scope: scope).save(
    XpLedger.restore(xp: 240, awarded: const []),
  );
  await tester.pumpWidget(
    MaterialApp(
      home: mathEntryForTest(
        userId: user,
        storage: storage,
        playIsland1Intro: false,
        unlockAllLessons: true, // 测试开关全开：落点仍应是第一个未学单元
      ),
    ),
  );
  await tester.pumpAndSettle();
}

String _banner(WidgetTester tester) {
  final banner = find.byKey(const Key('math-banner'));
  return tester
      .widgetList<Text>(
        find.descendant(of: banner, matching: find.byType(Text)),
      )
      .map((t) => t.data ?? '')
      .join('|');
}

void main() {
  testWidgets('无进度：落第一单元（开关全开也一样）', (tester) async {
    await _pump(tester, {});
    expect(_banner(tester), contains(unitSpecFor(1)!.entryText.split('（').first.trim()));
  });

  testWidgets('学完第 1、2 单元：落第三单元', (tester) async {
    final done = {
      for (final u in [1, 2])
        for (final l in lessonsOfUnit(u).where((l) => !l.extension))
          learnLessonId(l),
    };
    await _pump(tester, done);
    expect(_banner(tester), contains(unitSpecFor(3)!.entryText.split('（').first.trim()));
    expect(_banner(tester), isNot(contains(unitSpecFor(7)!.entryText.split('（').first.trim())));
  });

  testWidgets('每个单元行都有缩略图位', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 4000));
    await _pump(tester, {});
    expect(
      find.byKey(const Key('entry-thumb')).evaluate().length,
      mathUnitManifest.length,
    );
    await tester.binding.setSurfaceSize(null);
  });

  testWidgets('390×844 首屏 golden（落第一单元）', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    await _pump(tester, {});
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/ma132_entry_390x844.png'),
    );
    await tester.binding.setSurfaceSize(null);
  });
}
