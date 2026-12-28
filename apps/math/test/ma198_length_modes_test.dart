// MA-198 量具房：五种操作（拼量/先估后量/换条/比长短/限块数）的完整玩法，
// 两种屏宽（360×640、390×844）、读屏语义点按、走到结算页。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/length_judge.dart';
import 'package:lelexue_math/build/length_page.dart';
import 'package:lelexue_math/mastery/mastery_tracker.dart';
import 'package:material_ui/material_ui.dart';

List<LengthItem> _load() => parseLengthItems(
  File('assets/pep/g3a/data/math-g3-unit03-build-items.json').readAsStringSync(),
);

Future<void> _tap(WidgetTester t, String k) async {
  final f = find.byKey(Key(k));
  expect(f, findsOneWidget, reason: k);
  await t.ensureVisible(f);
  await t.tap(f);
  await t.pump();
}

Future<void> _add(WidgetTester t, String unit, int n) async {
  for (var i = 0; i < n; i++) {
    await _tap(t, 'length-add-$unit');
  }
}

void _inBounds(WidgetTester t, Size size, String k) {
  final c = t.getCenter(find.byKey(Key(k)));
  expect(Rect.fromLTWH(0, 0, size.width, size.height).contains(c), isTrue, reason: k);
}

Future<void> _play(WidgetTester t, Size size) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: LengthPracticePage(items: _load(), tracker: MasteryTracker()),
      ),
    ),
  );

  // 1 拼量：先拼长了（2 厘米），改错再拼对（1 厘米 8 毫米）。
  expect(find.byKey(const Key('length-object')), findsOneWidget);
  await _add(t, 'cm', 2);
  await _tap(t, 'length-check');
  expect(find.textContaining('长了'), findsOneWidget);
  await _tap(t, 'length-clear');
  await _add(t, 'cm', 1);
  await _add(t, 'mm', 8);
  _inBounds(t, size, 'length-check');
  await _tap(t, 'length-check');
  await _tap(t, 'length-next');

  // 2 先估后量：先选估计，再量，出现「你估的/量出的」。
  expect(find.byKey(const Key('length-opt-0')), findsOneWidget);
  expect(find.byKey(const Key('length-add-cm')), findsNothing);
  await _tap(t, 'length-opt-0'); // 估偏了也让继续，量完并排对比
  await _add(t, 'dm', 1);
  await _add(t, 'cm', 6); // 少 1 厘米
  await _tap(t, 'length-check');
  expect(find.textContaining('短了'), findsOneWidget);
  await _add(t, 'cm', 1);
  await _tap(t, 'length-check');
  expect(find.byKey(const Key('length-estimate-recap')), findsOneWidget);
  expect(find.textContaining('你估的：约 17 毫米'), findsOneWidget);
  expect(find.textContaining('量出的：1 分米 7 厘米'), findsOneWidget);
  await _tap(t, 'length-next');

  // 3 换条：10 块厘米条 → 并成 1 块分米条；先误检查，再并，再拆回来再并。
  expect(find.byKey(const Key('length-merge')), findsOneWidget);
  await _add(t, 'cm', 10);
  await _tap(t, 'length-check');
  expect(find.textContaining('还没有换成'), findsOneWidget);
  await _tap(t, 'length-merge');
  expect(find.byKey(const Key('length-placed-0')), findsOneWidget);
  expect(find.byKey(const Key('length-placed-1')), findsNothing);
  await _tap(t, 'length-placed-0'); // 点分米条拆开
  expect(find.byKey(const Key('length-placed-9')), findsOneWidget);
  await _tap(t, 'length-merge');
  await _tap(t, 'length-check');
  await _tap(t, 'length-next');

  // 4 比长短：拼铅笔 1 分米 2 厘米、语文书 1 分米 5 厘米，点更长的，选差多少。
  await _add(t, 'dm', 1);
  await _add(t, 'cm', 1); // 少
  await _tap(t, 'length-check');
  expect(find.textContaining('短了'), findsOneWidget);
  await _add(t, 'cm', 1);
  await _tap(t, 'length-check');
  expect(find.byKey(const Key('length-object-b')), findsOneWidget);
  await _add(t, 'dm', 1);
  await _add(t, 'cm', 5);
  await _tap(t, 'length-check');
  await _tap(t, 'length-longer-a'); // 答错：铅笔更短
  expect(find.textContaining('哪一条更长'), findsOneWidget);
  await _tap(t, 'length-longer-b');
  await _tap(t, 'length-diff-1'); // 差 30 厘米：不对
  expect(find.byKey(const Key('length-next')), findsNothing);
  await _tap(t, 'length-diff-0');
  await _tap(t, 'length-next');

  // 5 限块数：10 块厘米+毫米拼法超限，再改用分米条 8 块内拼对。
  expect(find.byKey(const Key('length-limit')), findsOneWidget);
  await _add(t, 'cm', 10);
  await _tap(t, 'length-check');
  expect(find.textContaining('块数多了'), findsOneWidget);
  await _tap(t, 'length-clear');
  await _add(t, 'dm', 1);
  await _add(t, 'cm', 2);
  await _add(t, 'mm', 5);
  await _tap(t, 'length-check');
  expect(find.byKey(const Key('length-next')), findsOneWidget);
  await _tap(t, 'length-next');

  // 结算页
  expect(find.byKey(const Key('length-progress')), findsNothing);
  expect(t.takeException(), isNull);
}

void main() {
  testWidgets('五种操作走完到结算页：390×844', (t) async {
    await _play(t, const Size(390, 844));
  });
  testWidgets('五种操作走完到结算页：360×640', (t) async {
    await _play(t, const Size(360, 640));
  });

  testWidgets('读屏：条块与拼板条块都有语义，点按即可摆放与撤回', (t) async {
    final h = t.ensureSemantics();
    t.view.physicalSize = const Size(360, 640);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LengthPracticePage(items: _load(), tracker: MasteryTracker()),
        ),
      ),
    );
    expect(find.bySemanticsLabel('放一块1 厘米条'), findsOneWidget);
    await t.tap(find.bySemanticsLabel('放一块1 厘米条'));
    await t.pump();
    expect(find.bySemanticsLabel('拼板上的1 厘米条，点一下撤回'), findsOneWidget);
    await t.tap(find.bySemanticsLabel('拼板上的1 厘米条，点一下撤回'));
    await t.pump();
    expect(find.byKey(const Key('length-placed-0')), findsNothing);
    h.dispose();
  });

  test('反馈文案与毫米换说法', () {
    expect(lengthText(125), '1 分米 2 厘米 5 毫米');
    expect(lengthText(170), '1 分米 7 厘米');
    expect(lengthText(18), '1 厘米 8 毫米');
  });
}
