import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/game_kit/engines.dart';
import 'package:shared/game_kit/game_kit.dart';
import 'package:shared/widgets/widgets.dart';

void main() {
  const ids = ['a', 'b', 'c', 'd'];
  late List<SortResult> results;

  SortEngine start({
    bool lock = false,
    SortMode mode = SortMode.linear,
    List<String> critical = const [],
  }) {
    final e = SortEngine(nowMs: () => 0);
    e.start(SortConfig(
      onAnswer: (_) {},
      onResult: results.add,
      id: 'q1',
      items: [for (final i in ids) SortItem(id: i, label: '项$i', hint: '提示$i')],
      expectedOrder: ids,
      shuffleSeed: 3,
      lockCorrect: lock,
      mode: mode,
      critical: critical,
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

  testWidgets('第一次判错就有文字提示（不只是红绿底色）；具体提示仍 3 次后才出', (tester) async {
    final e = start();
    await tester.pumpWidget(host(e));
    // 先打乱成必错：顺序不对时直接检查。
    if (e.order.join() == ids.join()) {
      await tester.tap(find.text('项${e.order[0]}'));
      await tester.pump();
      await tester.tap(find.text('项${e.order[1]}'));
      await tester.pump();
    }
    await tester.tap(find.text('检查'));
    await tester.pump();
    expect(find.text('还没全对，看看标红的位置再想想。'), findsOneWidget);
    expect(find.textContaining('提示：'), findsNothing);
  });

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
    final lockedIds = [
      for (final i in ids)
        if (e.isLocked(i)) i
    ];
    if (lockedIds.isEmpty) return; // 初始乱序恰无任何项在位时无锁定可测
    final before = e.order;
    await tester.tap(find.text('项${lockedIds.first}'));
    await tester.pump();
    final other = ids.firstWhere((i) => !e.isLocked(i));
    await tester.tap(find.text('项$other'));
    await tester.pump();
    expect(e.order, before);
  });

  testWidgets('键盘：点选后方向键上移下移所选项，回车确认', (tester) async {
    final e = start();
    final got = <SortResult>[];
    await tester.pumpWidget(host(e, on: got.add));
    final id = e.order[2];
    await tester.tap(find.text('项$id'));
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await tester.pump();
    expect(e.order.indexOf(id), 1);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await tester.pump();
    expect(e.order.indexOf(id), 0, reason: '到顶不越界');
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pump();
    expect(e.order.indexOf(id), 1);

    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    expect(got, hasLength(1), reason: '回车提交一次');
    expect(results, hasLength(1));
  });

  testWidgets('循环模式：旋转后的顺序经视图提交也算全对', (tester) async {
    final e = start(mode: SortMode.cyclic);
    final got = <SortResult>[];
    await tester.pumpWidget(host(e, on: got.add));
    // 用点选换位把顺序摆成 b c d a（正确顺序的旋转）。
    const want = ['b', 'c', 'd', 'a'];
    for (var pos = 0; pos < want.length; pos++) {
      if (e.order[pos] == want[pos]) continue;
      await tester.tap(find.text('项${e.order[pos]}'));
      await tester.pump();
      await tester.tap(find.text('项${want[pos]}'));
      await tester.pump();
    }
    expect(e.order, want);
    await tester.tap(find.text('检查'));
    await tester.pump();
    expect(got.single.completed, isTrue);
    expect(results.single.completed, isTrue);
    expect(find.text('全部在位！'), findsOneWidget);
  });

  testWidgets('critical 的错位项经视图提交后在结果里透传', (tester) async {
    final e = start(critical: ['a', 'b', 'c', 'd']);
    final got = <SortResult>[];
    await tester.pumpWidget(host(e, on: got.add));
    await tester.tap(find.text('检查'));
    await tester.pump();
    final expected = [
      for (final i in ids)
        if (got.single.inPlace[i] == false) i
    ];
    expect(expected, isNotEmpty);
    expect(got.single.misplacedCritical.toSet(), expected.toSet());
    expect(results.single.misplacedCritical.toSet(), expected.toSet());
  });

  testWidgets('选中项带 selected 语义', (tester) async {
    final h = tester.ensureSemantics();
    final e = start();
    await tester.pumpWidget(host(e));
    await tester.tap(find.text('项${e.order[0]}'));
    await tester.pump();
    final node = tester.getSemantics(find.text('项${e.order[0]}'));
    expect(node.flagsCollection.isSelected, isNotNull);
    expect(node.flagsCollection.isSelected.toString(), contains('isTrue'));
    h.dispose();
  });
}
