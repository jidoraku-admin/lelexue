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
    e.start(DragBuildConfig(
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
    ));
    return e;
  }

  Widget host(DragBuildEngine e) => MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(child: DragBuildView(engine: e)),
        ),
      );

  Finder slot(String id) => find.byKey(ValueKey('slot-$id'));
  Finder part(String id) => find.byKey(ValueKey('part-$id'));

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
        part('p1'), tester.getCenter(slot('s2')) - tester.getCenter(part('p1')));
    await tester.pump();
    expect(e.placements, isEmpty);
    await tester.drag(
        part('p1'), tester.getCenter(slot('s1')) - tester.getCenter(part('p1')));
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
}
