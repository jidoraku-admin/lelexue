// MA-142：结算页「下一步」首屏固定可见、应用结算无重复按钮、一题没答的文案、4-2 首题不进位。
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/math_settlement.dart';
import 'package:lelexue_math/unit01/judge.dart';
import 'package:lelexue_math/unit01/unit01_page.dart';
import 'package:material_ui/material_ui.dart';

Unit01Item _item(int i) => Unit01Item(
  id: 'math.g3.v1.u01.k00${i % 3 + 1}',
  game: 'match_viewpoint',
  prompt: '题 $i',
  answer: '对',
  distractors: const ['错'],
  hint: '提示 $i，这里写得长一点长一点长一点长一点长一点',
);

Future<void> _pump(
  WidgetTester t, {
  required int n,
  bool apply = false,
  bool last = false,
}) async {
  t.view.physicalSize = const Size(390, 844);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final items = [for (var i = 0; i < n; i++) _item(i)];
  await t.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: MathStepFlow(
          onNext: () {},
          isLast: last,
          child: Unit01Page(
            items: apply ? const [] : items,
            applyItems: apply ? items : const [],
            startInApply: apply,
            showConcepts: false,
          ),
        ),
      ),
    ),
  );
}

Future<void> _answerAll(WidgetTester t, int n) async {
  for (var i = 0; i < n; i++) {
    await t.tap(find.byKey(const Key('option-对')));
    await t.pump();
    await t.tap(find.text('下一题'));
    await t.pump();
  }
}

void main() {
  testWidgets('10 题练习结算：下一步固定在底部，首屏可见', (t) async {
    await _pump(t, n: 10);
    await _answerAll(t, 10);
    final next = find.byKey(const Key('math-settlement-next'));
    expect(next, findsOneWidget);
    expect(t.getRect(next).bottom, lessThanOrEqualTo(844));
    expect(t.getRect(next).top, greaterThanOrEqualTo(0));
    expect(find.text('下一步'), findsOneWidget);
  });

  testWidgets('应用结算：最后一步只有「完成，回到课」，没有重复的「回到课」', (t) async {
    await _pump(t, n: 3, apply: true, last: true);
    await _answerAll(t, 3);
    expect(find.text('完成，回到课'), findsOneWidget);
    expect(find.text('回到课'), findsNothing);
  });

  testWidgets('一题没答点「先到这里」：不写「别灰心」「0 / 0」', (t) async {
    await _pump(t, n: 3);
    await t.tap(find.text('先到这里'));
    await t.pump();
    expect(find.byKey(const Key('math-settlement-empty')), findsOneWidget);
    expect(find.textContaining('别灰心'), findsNothing);
    expect(find.textContaining('这一轮还没有答题'), findsOneWidget);
    expect(find.byKey(const Key('math-settlement-next')), findsOneWidget);
  });

  test('4-2 不进位课（k003）数据里的首题不进位', () {
    final d = jsonDecode(
      File('assets/pep/g3a/data/math-g3-unit04-place-value-items.json')
          .readAsStringSync(),
    );
    final first = (d['items'] as List).firstWhere(
      (e) => (e['knowledgePoint'] as String).endsWith('k003'),
    );
    expect(first['carryPlaces'], isEmpty, reason: first['id']);
    final a = first['multiplicand'] as int;
    final b = first['multiplier'] as int;
    for (final c in a.toString().split('')) {
      expect(int.parse(c) * b, lessThan(10), reason: first['id']);
    }
  });
}
