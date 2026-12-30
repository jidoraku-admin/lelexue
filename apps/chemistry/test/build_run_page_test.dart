import 'dart:io';

import 'package:flutter/services.dart';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/build_loader.dart';
import 'package:lelexue_chemistry/content/build_run_model.dart';
import 'package:lelexue_chemistry/scoring/chemistry_scoring.dart';
import 'package:lelexue_chemistry/slices/f01_build/build_run_page.dart';
import 'package:shared/core/core.dart';

BuildQuestion _q(String file, String key) =>
    parseBuildQuestions(File('assets/rj/g9a/data/$file').readAsStringSync())
        .firstWhere((b) => buildRunKey(b) == key);

BuildRunSpec _run(String key) => parseBuildRunSpecs(
  File('assets/rj/g9a/data/chemistry_build_run.json').readAsStringSync(),
)[key]!;

/// golden 用：加载共通包的思源黑体子集，让中文可读（否则 flutter_test 把汉字画成方块）。
Future<void> _loadCjkFont() async {
  final loader = FontLoader('GoldenCjk');
  for (final f in ['Regular', 'Bold']) {
    final bytes = File(
      '../../packages/shared/assets/fonts/NotoSansSC-$f-subset.ttf',
    ).readAsBytesSync();
    loader.addFont(Future.value(ByteData.sublistView(bytes)));
  }
  await loader.load();
}

Widget _app(ChemistryScoring s, BuildQuestion q, BuildRunSpec r) => MaterialApp(
  theme: ThemeData(fontFamily: 'GoldenCjk'),
  home: BuildRunPage(scoring: s, question: q, run: r),
);

/// 用点选方式装配：先点部件，再点槽位（引擎支持）。这里直接走引擎难以取到，
/// 所以页面测试只验证：进入、安全提示、试运行按钮、不累。
void main() {
  setUpAll(_loadCjkFont);
  testWidgets('B2-1：能进入，按钮叫「试运行」，保留不在家操作，无计时与排名', (tester) async {
    final q = _q('chemistry_unit2_build.json', 'B2-1');
    await tester.pumpWidget(
      _app(ChemistryScoring(userId: UserId('u')), q, _run('B2-1')),
    );
    await tester.tap(find.text('我读完了'));
    await tester.pump();
    expect(find.text('试运行'), findsOneWidget);
    expect(find.text('仅作教材实验示意，不在家操作'), findsOneWidget);
    // 决定 0094 补充：golden 图证明标题显示「排水法收集氧气的装配」，无 B2-1 编号。
    expect(find.textContaining('排水法收集氧气的装配'), findsOneWidget);
    expect(find.textContaining('B2-1'), findsNothing);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/build_run_title.png'),
    );
    for (final w in ['倒计时', '排名', '快点', '剩余时间']) {
      expect(find.textContaining(w), findsNothing);
    }
  });

  testWidgets('B2-1：点选装配，装错出漏气现象与原因，改对后运行成功', (tester) async {
    final q = _q('chemistry_unit2_build.json', 'B2-1');
    await tester.pumpWidget(
      _app(ChemistryScoring(userId: UserId('u')), q, _run('B2-1')),
    );
    await tester.tap(find.text('我读完了'));
    await tester.pump();
    Future<void> put(String slot, String part) async {
      await tester.ensureVisible(find.byKey(ValueKey('part-$part')));
      await tester.tap(find.byKey(ValueKey('part-$part')));
      await tester.pump();
      await tester.ensureVisible(find.byKey(ValueKey('slot-$slot')));
      await tester.pump();
      await tester.tap(find.byKey(ValueKey('slot-$slot')));
      await tester.pump();
    }

    await put('sl1', 'p1');
    await put('sl2', 'p4'); // 漏斗下端在液面以上
    await put('sl3', 'p5');
    await put('sl4', 'p6');
    await tester.tap(find.text('试运行'));
    await tester.pump();
    expect(find.byKey(const Key('run-stage-gas_leak')), findsWidgets);
    expect(find.byKey(const Key('run-reason-sl2')), findsOneWidget);
    expect(find.textContaining('装置运行正常'), findsNothing);
    // 改对：取下 sl2 再装 p3。
    await tester.ensureVisible(find.byKey(const ValueKey('slot-sl2')));
    await tester.tap(find.byKey(const ValueKey('slot-sl2')));
    await tester.pump();
    await put('sl2', 'p3');
    await tester.tap(find.text('试运行'));
    await tester.pump();
    expect(find.byKey(const Key('run-stage-bubbles')), findsOneWidget);
    expect(find.textContaining('装置运行正常'), findsOneWidget);
  });

  testWidgets('C-IN-81：窄屏装对四槽后槽色为绿、运行成功，无红槽与答对了并存', (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final q = _q('chemistry_unit2_build.json', 'B2-1');
    await tester.pumpWidget(
      RepaintBoundary(
        key: const ValueKey('golden'),
        child: _app(ChemistryScoring(userId: UserId('u')), q, _run('B2-1')),
      ),
    );
    await tester.tap(find.text('我读完了'));
    await tester.pump();
    for (final (slot, part) in [
      ('sl1', 'p1'),
      ('sl2', 'p3'),
      ('sl3', 'p5'),
      ('sl4', 'p6'),
    ]) {
      await tester.ensureVisible(find.byKey(ValueKey('part-$part')));
      await tester.tap(find.byKey(ValueKey('part-$part')));
      await tester.pump();
      await tester.ensureVisible(find.byKey(ValueKey('slot-$slot')));
      await tester.pump();
      await tester.tap(find.byKey(ValueKey('slot-$slot')));
      await tester.pump();
    }
    await tester.ensureVisible(find.text('试运行'));
    await tester.tap(find.text('试运行'));
    await tester.pump();
    expect(find.textContaining('装置运行正常'), findsOneWidget);
    for (final id in ['sl1', 'sl2', 'sl3', 'sl4']) {
      final box = tester.widget<Container>(
        find
            .descendant(
              of: find.byKey(ValueKey('slot-$id')),
              matching: find.byType(Container),
            )
            .first,
      );
      expect(
        (box.decoration! as BoxDecoration).color,
        const Color(0xFFDFF5E1),
        reason: '$id 槽全对应为绿',
      );
    }
    await expectLater(
      find.byKey(const ValueKey('golden')),
      matchesGoldenFile('goldens/build_run_done_green.png'),
    );
  });

  testWidgets('C-IN-81：加热固体五槽窄屏装对后槽全绿、第 5 槽可点，无红槽与答对了并存', (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final q = _q('chemistry_unit2_build.json', 'B2-2');
    await tester.pumpWidget(
      _app(ChemistryScoring(userId: UserId('u')), q, _run('B2-2')),
    );
    await tester.tap(find.text('我读完了'));
    await tester.pump();
    for (final (slot, part) in [
      ('sl1', 'p1'),
      ('sl2', 'p2'),
      ('sl3', 'p4'),
      ('sl4', 'p5'),
      ('sl5', 'p6'),
    ]) {
      await tester.ensureVisible(find.byKey(ValueKey('part-$part')));
      await tester.tap(find.byKey(ValueKey('part-$part')));
      await tester.pump();
      await tester.ensureVisible(find.byKey(ValueKey('slot-$slot')));
      await tester.pump();
      await tester.tap(find.byKey(ValueKey('slot-$slot')));
      await tester.pump();
    }
    await tester.ensureVisible(find.text('试运行'));
    await tester.tap(find.text('试运行'));
    await tester.pump();
    expect(find.textContaining('装置运行正常'), findsOneWidget);
    for (final id in ['sl1', 'sl2', 'sl3', 'sl4', 'sl5']) {
      final box = tester.widget<Container>(
        find
            .descendant(
              of: find.byKey(ValueKey('slot-$id')),
              matching: find.byType(Container),
            )
            .first,
      );
      expect(
        (box.decoration! as BoxDecoration).color,
        const Color(0xFFDFF5E1),
        reason: '$id 槽全对应为绿',
      );
    }
  });
  testWidgets('C-IN-85：真拖拽——拖错一个零件出提示、不进结算', (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final q = _q('chemistry_unit2_build.json', 'B2-1');
    await tester.pumpWidget(
      _app(ChemistryScoring(userId: UserId('u')), q, _run('B2-1')),
    );
    await tester.tap(find.text('我读完了'));
    await tester.pump();
    expect(find.text('撤回'), findsOneWidget);
    expect(find.text('清空'), findsOneWidget);
    Future<void> drag(String slot, String part) async {
      await tester.ensureVisible(find.byKey(ValueKey('part-$part')));
      await tester.pump();
      final from = tester.getCenter(find.byKey(ValueKey('part-$part')));
      await tester.ensureVisible(find.byKey(ValueKey('slot-$slot')));
      await tester.pump();
      final to = tester.getCenter(find.byKey(ValueKey('slot-$slot')));
      final g = await tester.startGesture(from);
      await tester.pump(const Duration(milliseconds: 50));
      await g.moveTo(to);
      await tester.pump(const Duration(milliseconds: 50));
      await g.up();
      await tester.pump();
    }

    // 拖错：第 1 槽放 p3，试运行后应出现原因提示且不进结算。
    await drag('sl1', 'p3');
    await tester.ensureVisible(find.text('试运行'));
    await tester.tap(find.text('试运行'));
    await tester.pump();
    expect(find.byKey(const Key('run-to-settlement')), findsNothing);
    expect(find.textContaining('装置还没运行成功'), findsOneWidget);
  });

  testWidgets('C-IN-85：真拖拽——拖对全部零件槽全绿并进结算页', (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final q = _q('chemistry_unit2_build.json', 'B2-1');
    await tester.pumpWidget(
      _app(ChemistryScoring(userId: UserId('u')), q, _run('B2-1')),
    );
    await tester.tap(find.text('我读完了'));
    await tester.pump();
    expect(find.text('撤回'), findsOneWidget);
    expect(find.text('清空'), findsOneWidget);
    Future<void> drag(String slot, String part) async {
      await tester.ensureVisible(find.byKey(ValueKey('part-$part')));
      await tester.pump();
      final from = tester.getCenter(find.byKey(ValueKey('part-$part')));
      await tester.ensureVisible(find.byKey(ValueKey('slot-$slot')));
      await tester.pump();
      final to = tester.getCenter(find.byKey(ValueKey('slot-$slot')));
      final g = await tester.startGesture(from);
      await tester.pump(const Duration(milliseconds: 50));
      await g.moveTo(to);
      await tester.pump(const Duration(milliseconds: 50));
      await g.up();
      await tester.pump();
    }

    for (final (slot, part) in [
      ('sl1', 'p1'),
      ('sl2', 'p3'),
      ('sl3', 'p5'),
      ('sl4', 'p6'),
    ]) {
      await drag(slot, part);
    }
    await tester.ensureVisible(find.text('试运行'));
    await tester.tap(find.text('试运行'));
    await tester.pump();
    expect(find.textContaining('装置运行正常'), findsOneWidget);
    for (final id in ['sl1', 'sl2', 'sl3', 'sl4']) {
      final box = tester.widget<Container>(
        find
            .descendant(
              of: find.byKey(ValueKey('slot-$id')),
              matching: find.byType(Container),
            )
            .first,
      );
      expect((box.decoration! as BoxDecoration).color, const Color(0xFFDFF5E1));
    }
    await tester.ensureVisible(find.byKey(const Key('run-to-settlement')));
    await tester.tap(find.byKey(const Key('run-to-settlement')));
    await tester.pump();
    expect(find.byKey(const Key('run-to-settlement')), findsNothing);
  });

  testWidgets('C-IN-84：装对后点「看本局结算」进统一结算页，有乐乐、星级、下一步', (tester) async {
    final q = _q('chemistry_unit2_build.json', 'B2-1');
    await tester.pumpWidget(
      _app(ChemistryScoring(userId: UserId('u')), q, _run('B2-1')),
    );
    await tester.tap(find.text('我读完了'));
    await tester.pump();
    for (final (slot, part) in [
      ('sl1', 'p1'),
      ('sl2', 'p3'),
      ('sl3', 'p5'),
      ('sl4', 'p6'),
    ]) {
      await tester.ensureVisible(find.byKey(ValueKey('part-$part')));
      await tester.tap(find.byKey(ValueKey('part-$part')));
      await tester.pump();
      await tester.ensureVisible(find.byKey(ValueKey('slot-$slot')));
      await tester.pump();
      await tester.tap(find.byKey(ValueKey('slot-$slot')));
      await tester.pump();
    }
    await tester.ensureVisible(find.text('试运行'));
    await tester.tap(find.text('试运行'));
    await tester.pump();
    await tester.ensureVisible(find.byKey(const Key('run-to-settlement')));
    await tester.tap(find.byKey(const Key('run-to-settlement')));
    await tester.pump();
    expect(find.byKey(const Key('chem-settlement')), findsOneWidget);
    expect(find.textContaining('回到课'), findsWidgets);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/build_run_settlement.png'),
    );
  });

  testWidgets('C-IN-88：槽内文字横排完整、失败提示不挡拖拽、失败后成功不低于 2 星', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final q = _q('chemistry_unit2_build.json', 'B2-1');
    await tester.pumpWidget(
      _app(ChemistryScoring(userId: UserId('u')), q, _run('B2-1')),
    );
    await tester.tap(find.text('我读完了'));
    await tester.pump();
    Future<void> drag(String slot, String part) async {
      // 失败后页面变长：先让槽可见，再取两者坐标，避免部件被滚出屏幕。
      await tester.ensureVisible(find.byKey(ValueKey('slot-$slot')));
      await tester.pump();
      final from = tester.getCenter(find.byKey(ValueKey('part-$part')));
      final to = tester.getCenter(find.byKey(ValueKey('slot-$slot')));
      final g = await tester.startGesture(from);
      await tester.pump(const Duration(milliseconds: 50));
      await g.moveTo(to);
      await tester.pump(const Duration(milliseconds: 50));
      await g.up();
      await tester.pump();
    }

    // 拖入后槽内文字：放得下整句（槽宽 ≥ 120），不竖排。
    await drag('sl1', 'p2');
    final slotBox = tester.getSize(find.byKey(const ValueKey('slot-sl1')));
    expect(slotBox.width, greaterThanOrEqualTo(kSlotMinW));
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('slot-sl1')),
        matching: find.text('空水槽（没有水）'),
      ),
      findsOneWidget,
    );
    // 试运行失败：出提示条，没有「我知道了」卡。
    await tester.ensureVisible(find.text('试运行'));
    await tester.tap(find.text('试运行'));
    await tester.pump();
    expect(find.byKey(const Key('build-fail-tip')), findsOneWidget);
    expect(find.text('我知道了'), findsNothing);
    // 不关提示（也不点任何按钮），直接拖：先把错的拖到别处无效，这里用清空后重拖。
    await tester.ensureVisible(find.text('清空'));
    await tester.tap(find.text('清空'));
    await tester.pump();
    expect(find.byKey(const Key('build-fail-tip')), findsOneWidget);
    for (final (slot, part) in [
      ('sl1', 'p1'),
      ('sl2', 'p3'),
      ('sl3', 'p5'),
      ('sl4', 'p6'),
    ]) {
      await drag(slot, part);
    }
    await tester.ensureVisible(find.text('试运行'));
    await tester.tap(find.text('试运行'));
    await tester.pump();
    await tester.ensureVisible(find.byKey(const Key('run-to-settlement')));
    await tester.tap(find.byKey(const Key('run-to-settlement')));
    await tester.pump();
    expect(find.byKey(const Key('chem-settlement')), findsOneWidget);
    expect(find.text('再练一练就更好了'), findsNothing);
    expect(find.text('做得不错！'), findsOneWidget);
  });

  testWidgets('safety 非空的题先读安全提示，读完才出现装配区', (tester) async {
    final q = _q('chemistry_unit2_build.json', 'B2-2');
    expect(q.safety, isNotEmpty);
    await tester.pumpWidget(
      _app(ChemistryScoring(userId: UserId('u')), q, _run('B2-2')),
    );
    expect(find.textContaining('安全提示'), findsOneWidget);
    expect(find.text('试运行'), findsNothing);
    await tester.tap(find.text('我读完了'));
    await tester.pump();
    expect(find.text('试运行'), findsOneWidget);
  });

  testWidgets('C-IN-81：B2-1 排水法先出安全提示页，读完才出现装配区', (tester) async {
    final q = _q('chemistry_unit2_build.json', 'B2-1');
    expect(q.safety, contains('导管移出水面'));
    await tester.pumpWidget(
      _app(ChemistryScoring(userId: UserId('u')), q, _run('B2-1')),
    );
    expect(find.textContaining('安全提示'), findsOneWidget);
    expect(find.text('试运行'), findsNothing);
    await tester.tap(find.text('我读完了'));
    await tester.pump();
    expect(find.text('试运行'), findsOneWidget);
  });

  testWidgets('空装配点试运行：只给「再试试」，不泄露答案，可重试且不扣分', (tester) async {
    final q = _q('chemistry_unit2_build.json', 'B2-1');
    await tester.pumpWidget(
      _app(ChemistryScoring(userId: UserId('u')), q, _run('B2-1')),
    );
    await tester.tap(find.text('我读完了'));
    await tester.pump();
    await tester.ensureVisible(find.text('试运行'));
    await tester.tap(find.text('试运行'));
    await tester.pump();
    expect(find.byKey(const Key('run-stage-still')), findsOneWidget);
    expect(find.textContaining('再试试'), findsOneWidget);
    expect(find.textContaining('装置运行正常'), findsNothing);
    expect(find.byKey(const Key('run-reason-sl2')), findsNothing);
    // 再点一次仍可试运行（无限重试）。
    await tester.ensureVisible(find.text('试运行'));
    await tester.tap(find.text('试运行'));
    await tester.pump();
    expect(find.textContaining('再试试'), findsOneWidget);
  });

  testWidgets('只换数据：另一课的 fixture 用同一页面跑通', (tester) async {
    const buildJson =
        '{"builds":[{"id":"fx.1","knowledgePointId":"chemistry.g9.v1.u02.k002",'
        '"level":2,"title":"Z9-9 夹具装置","explain":"夹具讲解",'
        '"answer":{"placements":{"s1":"p1"}},"extra":{"critical":[]},'
        '"options":{"slots":[{"id":"s1","acceptsKind":["a"],"x":0,"y":0}],'
        '"parts":[{"id":"p1","kind":"a","label":"甲"},{"id":"p2","kind":"a","label":"乙"}]}}]}';
    const runJson =
        '{"runs":[{"buildKey":"Z9-9","ok":{"sceneKey":"bubbles","caption":"好"},'
        '"failReasons":[{"slotId":"s1","wrongPartId":"p2","sceneKey":"gas_leak","message":"漏了"}]}]}';
    final q = parseBuildQuestions(buildJson).single;
    final run = parseBuildRunSpecs(runJson)['Z9-9']!;
    validateRunSpec(q, run);
    await tester.pumpWidget(
      _app(ChemistryScoring(userId: UserId('u')), q, run),
    );
    expect(find.text('试运行'), findsOneWidget);
    expect(resolveRun(q, {'s1': 'p2'}, run).scene.sceneKey, 'gas_leak');
    expect(resolveRun(q, {'s1': 'p1'}, run).ok, isTrue);
  });
}
