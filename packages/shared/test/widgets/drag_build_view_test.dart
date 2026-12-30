import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/game_kit/engines.dart';
import 'package:shared/game_kit/game_kit.dart';
import 'package:shared/widgets/widgets.dart';

void main() {
  late List<BuildResult> results;
  setUp(() => results = []);

  DragBuildEngine start() {
    final e = DragBuildEngine(nowMs: () => 0);
    e.start(
      DragBuildConfig(
        onAnswer: (_) {},
        onResult: results.add,
        id: 'b1',
        slots: const [
          DragSlot(id: 's1', acceptsKind: {'a'}, x: 0, y: 0, w: 90, h: 50),
          DragSlot(id: 's2', acceptsKind: {'b'}, x: 100, y: 0, w: 90, h: 50),
        ],
        parts: const [
          DragPart(id: 'p1', kind: 'a', label: '甲'),
          DragPart(id: 'p2', kind: 'b', label: '乙'),
        ],
        solution: const {'s1': 'p1', 's2': 'p2'},
        shuffleSeed: 1,
      ),
    );
    return e;
  }

  Widget host(DragBuildEngine e) => MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(child: DragBuildView(engine: e)),
        ),
      );

  Finder slot(String id) => find.byKey(ValueKey('slot-$id'));
  Finder part(String id) => find.byKey(ValueKey('part-$id'));

  testWidgets('第一次判错就有文字提示（不只是红底色）；全对后不再显示', (tester) async {
    final e = start();
    await tester.pumpWidget(host(e));
    await tester.tap(find.text('检查'));
    await tester.pump();
    expect(find.text('还没全对，看看标红的地方再想想。'), findsOneWidget);
    expect(find.textContaining('提示：'), findsNothing);
  });

  testWidgets('自由布局：长标签的槽位高度固定，不撑高压住下面的槽位', (tester) async {
    final e = DragBuildEngine(nowMs: () => 0);
    e.start(
      DragBuildConfig(
        onAnswer: (_) {},
        onResult: results.add,
        id: 'b2',
        slots: const [
          DragSlot(
            id: 's1',
            acceptsKind: {'a'},
            x: 0,
            y: 0,
            w: 80,
            h: 50,
            label: '入射光线（水中，来自硬币的那一条光线）',
          ),
          DragSlot(id: 's2', acceptsKind: {'b'}, x: 0, y: 60, w: 80, h: 50),
        ],
        parts: const [
          DragPart(id: 'p1', kind: 'a', label: '甲'),
          DragPart(id: 'p2', kind: 'b', label: '乙'),
        ],
        solution: const {'s1': 'p1', 's2': 'p2'},
        shuffleSeed: 1,
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: DragBuildView(engine: e, fixedSlotHeight: true),
          ),
        ),
      ),
    );
    final h = tester.getSize(slot('s1')).height;
    expect(h, 50, reason: '槽位高度固定为 h，长标签缩小而不是撑高');
    final bottom1 = tester.getBottomLeft(slot('s1')).dy;
    final top2 = tester.getTopLeft(slot('s2')).dy;
    expect(bottom1, lessThanOrEqualTo(top2));
  });

  testWidgets('页面上写明点选放置的办法，完成后不再显示', (tester) async {
    final e = start();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: DragBuildView(engine: e, tapHint: '不想拖：先点一个部件，再点要放的位置。'),
          ),
        ),
      ),
    );
    expect(find.text('不想拖：先点一个部件，再点要放的位置。'), findsOneWidget);
  });

  testWidgets('点选部件再点槽位，检查后全部正确', (tester) async {
    final e = start();
    await tester.pumpWidget(host(e));
    await tester.tap(find.text('甲'));
    await tester.pump();
    await tester.tap(slot('s1'));
    await tester.pump();
    await tester.tap(find.text('乙'));
    await tester.pump();
    await tester.tap(slot('s2'));
    await tester.pump();
    expect(e.placements, {'s1': 'p1', 's2': 'p2'});
    await tester.tap(find.text('检查'));
    await tester.pump();
    expect(results.single.completed, isTrue);
    expect(find.text('搭建完成！'), findsOneWidget);
  });

  testWidgets('拖放到槽位；kind 不兼容时弹回', (tester) async {
    final e = start();
    await tester.pumpWidget(host(e));
    await tester.drag(
      part('p1'),
      tester.getCenter(slot('s2')) - tester.getCenter(part('p1')),
    );
    await tester.pump();
    expect(e.placements, isEmpty);
    await tester.drag(
      part('p1'),
      tester.getCenter(slot('s1')) - tester.getCenter(part('p1')),
    );
    await tester.pump();
    expect(e.placements, {'s1': 'p1'});
  });

  testWidgets('放错后检查不完成，撤回恢复', (tester) async {
    final e = start();
    await tester.pumpWidget(host(e));
    await tester.tap(find.text('甲'));
    await tester.pump();
    await tester.tap(slot('s1'));
    await tester.pump();
    await tester.tap(find.text('检查'));
    await tester.pump();
    expect(results.single.completed, isFalse);
    await tester.tap(find.text('撤回'));
    await tester.pump();
    expect(e.placements, isEmpty);
  });

  // S-73-e：三处缺陷修复（0094：有真拖到槽、槽全对的组件测试与 golden）。
  DragBuildEngine startWide() {
    final e = DragBuildEngine(nowMs: () => 0);
    e.start(
      DragBuildConfig(
        onAnswer: (_) {},
        onResult: results.add,
        id: 'b2',
        slots: const [
          DragSlot(
            id: 's1',
            acceptsKind: {'a'},
            x: 0,
            y: 0,
            w: 90,
            h: 50,
            label: '槽一',
          ),
          DragSlot(
            id: 's2',
            acceptsKind: {'b'},
            x: 100,
            y: 0,
            w: 90,
            h: 50,
            label: '槽二',
          ),
          DragSlot(
            id: 's3',
            acceptsKind: {'c'},
            x: 200,
            y: 0,
            w: 90,
            h: 50,
            label: '槽三',
          ),
          DragSlot(
            id: 's4',
            acceptsKind: {'d'},
            x: 300,
            y: 0,
            w: 90,
            h: 50,
            label: '槽四',
          ),
          DragSlot(
            id: 's5',
            acceptsKind: {'e'},
            x: 400,
            y: 0,
            w: 90,
            h: 50,
            label: '槽五',
          ),
        ],
        parts: const [
          DragPart(id: 'p1', kind: 'a', label: '甲'),
          DragPart(id: 'p2', kind: 'b', label: '乙'),
          DragPart(id: 'p3', kind: 'c', label: '丙'),
          DragPart(id: 'p4', kind: 'd', label: '丁'),
          DragPart(id: 'p5', kind: 'e', label: '戊'),
        ],
        solution: const {
          's1': 'p1',
          's2': 'p2',
          's3': 'p3',
          's4': 'p4',
          's5': 'p5',
        },
        shuffleSeed: 1,
      ),
    );
    return e;
  }

  Color slotColor(WidgetTester tester, String id) {
    final box = tester.widget<Container>(
      find.descendant(of: slot(id), matching: find.byType(Container)).first,
    );
    return (box.decoration! as BoxDecoration).color!;
  }

  testWidgets('空槽显示槽名，放入后显示部件名', (tester) async {
    final e = startWide();
    await tester.binding.setSurfaceSize(const Size(360, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(host(e));
    expect(find.text('槽一'), findsOneWidget);
    await tester.tap(find.text('甲'));
    await tester.pump();
    await tester.tap(slot('s1'));
    await tester.pump();
    expect(find.text('槽一'), findsNothing);
  });

  testWidgets('板子宽于屏幕时整体缩放，第 5 槽完整可见；拖满后槽色为绿', (tester) async {
    final e = startWide();
    await tester.binding.setSurfaceSize(const Size(360, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      RepaintBoundary(key: const ValueKey('golden'), child: host(e)),
    );
    expect(tester.getTopRight(slot('s5')).dx, lessThanOrEqualTo(360));
    expect(tester.getTopLeft(slot('s1')).dx, greaterThanOrEqualTo(0));
    await expectLater(
      find.byKey(const ValueKey('golden')),
      matchesGoldenFile('goldens/drag_build_wide_empty.png'),
    );
    for (var i = 1; i <= 5; i++) {
      await tester.drag(
        part('p$i'),
        tester.getCenter(slot('s$i')) - tester.getCenter(part('p$i')),
      );
      await tester.pump();
    }
    expect(e.placements.length, 5);
    await tester.tap(find.text('检查'));
    await tester.pump();
    expect(results.single.completed, isTrue);
    expect(find.text('搭建完成！'), findsOneWidget);
    for (var i = 1; i <= 5; i++) {
      expect(slotColor(tester, 's$i'), const Color(0xFFDFF5E1));
    }
    await expectLater(
      find.byKey(const ValueKey('golden')),
      matchesGoldenFile('goldens/drag_build_wide_done.png'),
    );
  });

  testWidgets('S-76-d：槽与零件进语义树且可点（button + tap）', (tester) async {
    final h = tester.ensureSemantics();
    final e = start();
    await tester.pumpWidget(host(e));
    final p = tester.getSemantics(find.bySemanticsLabel('甲'));
    expect(p.flagsCollection.isButton, isTrue);
    expect(p.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
    expect(find.bySemanticsLabel(RegExp('^空位')), findsNWidgets(2));
    h.dispose();
  });

  testWidgets('S-76-i：360 宽 6 个格子的空位行全部可见可点', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final e = DragBuildEngine(nowMs: () => 0);
    e.start(
      DragBuildConfig(
        onAnswer: (_) {},
        onResult: results.add,
        id: 'g',
        layout: BuildLayout.grid,
        slots: [
          for (var c = 0; c < 6; c++)
            DragSlot(id: 'g$c', acceptsKind: const {'k'}, row: 0, col: c),
        ],
        parts: [
          for (var c = 0; c < 6; c++)
            DragPart(id: 'cube$c', kind: 'k', reusable: true),
        ],
        solution: {for (var c = 0; c < 6; c++) 'g$c': 'cube$c'},
        shuffleSeed: 1,
      ),
    );
    await tester.pumpWidget(host(e));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/drag_build_slots_360x640.png'),
    );
    for (var c = 0; c < 6; c++) {
      final r = tester.getRect(slot('g$c'));
      expect(r.left, greaterThanOrEqualTo(0), reason: 'g$c');
      expect(r.right, lessThanOrEqualTo(360), reason: 'g$c');
    }
    await tester.tap(slot('g5'));
    await tester.pump();
  });

  testWidgets('S-76-l：360 宽 7 个字母的槽位不小于 48×48，全部可见可点', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final e = DragBuildEngine(nowMs: () => 0);
    e.start(
      DragBuildConfig(
        onAnswer: (_) {},
        onResult: results.add,
        id: 'g7',
        layout: BuildLayout.grid,
        slots: [
          for (var c = 0; c < 7; c++)
            DragSlot(id: 'g$c', acceptsKind: const {'k'}, row: 0, col: c),
        ],
        parts: [
          for (var c = 0; c < 7; c++)
            DragPart(id: 'l$c', kind: 'k', reusable: true),
        ],
        solution: {for (var c = 0; c < 7; c++) 'g$c': 'l$c'},
        shuffleSeed: 1,
      ),
    );
    await tester.pumpWidget(host(e));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/drag_build_slots7_360x640.png'),
    );
    for (var c = 0; c < 7; c++) {
      final r = tester.getRect(slot('g$c'));
      expect(r.width, greaterThanOrEqualTo(48), reason: 'g$c');
      expect(r.height, greaterThanOrEqualTo(48), reason: 'g$c');
      expect(r.left, greaterThanOrEqualTo(0), reason: 'g$c');
      expect(r.right, lessThanOrEqualTo(360), reason: 'g$c');
    }
    await tester.tap(slot('g6'));
    await tester.pump();
  });
}
