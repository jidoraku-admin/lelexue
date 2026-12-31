// 换册自动测试（S-54-a，Refs #8148）：假册 pep/g3b（自编，只在 test/fixtures）走通
// 选册（editions 解析、入口参数）、学、练、闯、进度分册；单元考待考试接入（#8716 S-82-c）。
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/catalog/math_catalog.dart';
import 'package:lelexue_math/entry.dart';
import 'package:lelexue_math/progress/math_progress.dart';
import 'package:lelexue_math/progress/progress_scope.dart';
import 'package:lelexue_math/xp/xp_ledger.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/progress/progress_store.dart';
import 'package:shared/widgets/widgets.dart' show ChoiceTile, PracticeOption;

import 'package:lelexue_math/unit01/unit01_loader.dart';

import 'back_helper.dart';
import 'lesson_nav.dart';

const _fixtureRoot = 'test/fixtures/fake_volume/';

/// 先读假册 fixtures，读不到再读真实资源；editions.json 在真实内容上追加假册 g3b。
Future<String> _read(String path) async {
  if (path == 'assets/editions.json') {
    final m = jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;
    final ed = (m['editions'] as List).first as Map<String, dynamic>;
    final grade = (ed['grades'] as List).first as Map<String, dynamic>;
    (grade['volumes'] as List).add({
      'code': 'g3b',
      'name': '下册（假）',
      'catalog': 'pep/g3b/catalog.json',
      'status': 'published',
    });
    return jsonEncode(m);
  }
  final f = File('$_fixtureRoot$path');
  // 同步读盘：测试里不依赖真实 IO 的事件循环时序。
  return (f.existsSync() ? f : File(path)).readAsStringSync();
}

void main() {
  mathAutoAdvanceDelay = null;
  mathGroupSize = null;
  tearDown(MathCatalogRegistry.reset);

  test('editions：能解析到假册；只给册、未发布或未知时回落默认册', () async {
    final raw = await _read('assets/editions.json');
    expect(
      catalogPathFromEditions(raw, edition: 'pep', volume: 'g3b'),
      'pep/g3b/catalog.json',
    );
    expect(
      catalogPathFromEditions(raw, volume: 'g3b'),
      'pep/g3b/catalog.json',
      reason: 'edition 缺省沿用默认版本',
    );
    expect(
      catalogPathFromEditions(raw, edition: 'pep', volume: 'g9z'),
      'pep/g3a/catalog.json',
    );
    expect(catalogPathFromEditions(raw), 'pep/g3a/catalog.json');
  });

  testWidgets('入口传 edition/volume：进假册；换回默认册；不传则保持当前册', (tester) async {
    Widget gate({String? e, String? v}) => MaterialApp(
      home: MathCatalogGate(
        edition: e,
        volume: v,
        read: _read,
        child: mathEntryForTest(
          userId: UserId('vol-a'),
          playIsland1Intro: false,
          fixtureRoot: _fixtureRoot,
        ),
      ),
    );
    await tester.pumpWidget(gate(e: 'pep', v: 'g3b'));
    await tester.pumpAndSettle();
    expect(MathCatalogRegistry.current.volume, 'g3b');
    expect(find.byKey(const Key('math-unit01')), findsOneWidget);
    expect(find.textContaining('假单元'), findsWidgets);

    await tester.pumpWidget(gate(e: 'pep', v: 'g3a'));
    await tester.pumpAndSettle();
    expect(MathCatalogRegistry.current.volume, 'g3a');
    expect(find.textContaining('观察物体'), findsWidgets);

    // 不传册：沿用已装目录，用户现有流程不变。
    await tester.pumpWidget(gate());
    await tester.pumpAndSettle();
    expect(MathCatalogRegistry.current.volume, 'g3a');
  });

  testWidgets('假册：学（读本册讲解）、练、闯 都能走到结算', (tester) async {
    await loadMathCatalog(_read, edition: 'pep', volume: 'g3b', force: true);
    Future<void> openLesson(String step) async {
      await tester.pumpWidget(
        MaterialApp(
          key: UniqueKey(),
          home: mathEntryForTest(
            userId: UserId('vol-b'),
            playIsland1Intro: false,
            fixtureRoot: _fixtureRoot,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('math-unit01')));
      await tester.pumpAndSettle();
      await enterLessonStep(tester, 1, 1, step: step);
    }

    // 学：本册讲解（learn/unit01.json）
    await openLesson('learn');
    expect(find.byKey(const Key('learn-screen')), findsOneWidget);

    // 练、闯：答到结算
    for (final step in ['observe', 'apply']) {
      final done = step == 'apply' ? 'apply-summary' : 'summary';
      await openLesson(step);
      var guard = 0;
      while (find.byKey(Key(done)).evaluate().isEmpty && guard++ < 20) {
        final nextRound = find.byKey(const Key('apply-next-round'));
        if (nextRound.evaluate().isNotEmpty) {
          await tester.tap(nextRound);
          await tester.pumpAndSettle();
          continue;
        }
        final opt = find.byWidgetPredicate(
          (w) => (w is ChoiceTile || w is PracticeOption) && w.key.toString().contains('option-'),
        );
        await tester.tap(opt.first);
        await tester.pump();
        await tester.pumpAndSettle();
        await tapNext(tester);
        await tester.pumpAndSettle();
      }
      expect(find.byKey(Key(done)), findsOneWidget, reason: step);
    }
  });

  test('进度分册：假册保存不动默认册；旧键仍读作默认册', () async {
    final s = InMemoryProgressStorage();
    final u = UserId('vol-c');
    final key = ProgressKey(
      subject: SubjectCode.math,
      userId: u,
      scope: 'progress',
    );
    await s.write(key, const MathProgress(xp: 40, awarded: {'a|1'}).toJson());
    final g3a = MathProgressScope(edition: 'pep', volume: 'g3a');
    final g3b = MathProgressScope(edition: 'pep', volume: 'g3b');
    await MathProgressRepository(
      s,
      userId: u,
      scope: g3b,
    ).save(XpLedger.restore(xp: 5, awarded: {'b|1'}));
    expect(
      (await MathProgressRepository(s, userId: u, scope: g3a).load()).xp,
      40,
    );
    expect(
      (await MathProgressRepository(s, userId: u, scope: g3b).load()).xp,
      5,
    );
    expect(await s.read(key), isNotNull, reason: '旧键不清空');
  });

  test(
    '单元考：数学尚未接入考试（待 #8716 S-82-c），接入后在此补测',
    () {},
    skip: '依赖 S-82-c 考试接入（Refs #8716）',
  );
}
