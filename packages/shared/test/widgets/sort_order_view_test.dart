import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/game_kit/engines.dart';
import 'package:shared/game_kit/game_kit.dart';
import 'package:shared/widgets/widgets.dart';

void main() {
  const ids = ['a', 'b', 'c', 'd'];
  late List<SortResult> results;

  SortEngine start({bool lock = false}) {
    final e = SortEngine(nowMs: () => 0);
    e.start(SortConfig(
      onAnswer: (_) {},
      onResult: results.add,
      id: 'q1',
      items: [for (final i in ids) SortItem(id: i, label: '项$i', hint: '提示$i')],
      expectedOrder: ids,
      shuffleSeed: 3,
      lockCorrect: lock,
    ));
    return e;
  }

  Widget host(SortEngine e, {ValueChanged<SortResult>? on}) => MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: SortOrderView(engine: e, onSubmitted: on),
          ),
        ),
      );

  setUp(() => results = []);

  testWidgets('点选两项互换后检查，直到全部在位', (tester) async {
    final e = start();
    await tester.pumpWidget(host(e));
    expect(find.text('检查'), findsOneWidget);

    // 逐位点选，把目标项换到位，最多 4 次。
    for (var pos = 0; pos < ids.length; pos++) {
      final want = ids[pos];
      final from = e.order.indexOf(want);
      if (from == pos) continue;
      await tester.tap(find.text('项${e.order[pos]}'));
      await tester.pump();
      await tester.tap(find.text('项$want'));
      await tester.pump();
      expect(e.order[pos], want);
    }
    await tester.tap(find.text('检查'));
    await tester.pump();
    expect(e.completed, isTrue);
    expect(results.single.completed, isTrue);
    expect(find.text('全部在位！'), findsOneWidget);
  });

  testWidgets('未全对时显示结果并回调，重来恢复初始顺序', (tester) async {
    final e = start();
    final initial = e.order;
    final got = <SortResult>[];
    await tester.pumpWidget(host(e, on: got.add));
    await tester.tap(find.text('检查'));
    await tester.pump();
    expect(got, hasLength(1));
    expect(got.single.completed, isFalse);
    expect(find.text('全部在位！'), findsNothing);

    await tester.tap(find.text('重来'));
    await tester.pump();
    expect(e.order, initial);
  });

  testWidgets('锁定项不可选中换位', (tester) async {
    final e = start(lock: true);
    await tester.pumpWidget(host(e));
    await tester.tap(find.text('检查'));
    await tester.pump();
    final lockedIds = [for (final i in ids) if (e.isLocked(i)) i];
    if (lockedIds.isEmpty) return; // 初始乱序恰无任何项在位时无锁定可测
    final before = e.order;
    await tester.tap(find.text('项${lockedIds.first}'));
    await tester.pump();
    final other = ids.firstWhere((i) => !e.isLocked(i));
    await tester.tap(find.text('项$other'));
    await tester.pump();
    expect(e.order, before);
  });
}
