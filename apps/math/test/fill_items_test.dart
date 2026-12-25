// MA-94：数字输入/填空单元题型（math.apply_fill）：解析、判题、作答界面。
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/unit01/items_loader.dart';
import 'package:lelexue_math/unit01/judge.dart';
import 'package:lelexue_math/unit01/unit01_page.dart';
import 'package:lelexue_math/units/unit_manifest.dart';
import 'package:material_ui/material_ui.dart';

String _src(Map<String, dynamic> item) => jsonEncode({
  'items': [item],
});

Map<String, dynamic> _fill({Object? values = const ['3', '3']}) => {
  'id': 'math.g3.v1.u04.a077',
  'knowledgePoints': ['math.g3.v1.u04.k012'],
  'itemType': 'math.apply_fill',
  'stem': {'text': '300 是 __ 位数，号码至少 __ 位。'},
  'answer': {'kind': 'fill', 'values': values},
  'params': {'hint': '视视：数一数。'},
};

const _games = {'apply_choice', 'apply_fill'};

void main() {
  test('解析填空题：无 options，blanks 与展示答案', () {
    final item = parseUnit01Items(_src(_fill()), allowedGames: _games).single;
    expect(item.isFill, isTrue);
    expect(item.blanks, ['3', '3']);
    expect(item.options, isEmpty);
    expect(item.game, 'apply_fill');
  });

  test('填空题格式错误会被拒绝', () {
    final bads = <Map<String, dynamic>>[
      _fill(values: <String>[]),
      _fill(values: 'x'),
      {..._fill(), 'options': []},
      {
        ..._fill(),
        'answer': {'kind': 'choice', 'index': 0},
      },
    ];
    for (final bad in bads) {
      expect(
        () => parseUnit01Items(_src(bad), allowedGames: _games),
        throwsFormatException,
      );
    }
    expect(
      () => parseUnit01Items(_src(_fill()), allowedGames: {'apply_choice'}),
      throwsFormatException,
    );
  });

  test('判题：空数必须一致，去空白，全角数字等同半角', () {
    final item = parseUnit01Items(_src(_fill()), allowedGames: _games).single;
    expect(judgeFill(item, ['3', '3']), isTrue);
    expect(judgeFill(item, [' 3 ', '３']), isTrue);
    expect(judgeFill(item, ['3', '2']), isFalse);
    expect(judgeFill(item, ['3']), isFalse);
    expect(judgeFill(item, ['3', '3', '3']), isFalse);
  });

  test('第 4 单元 a075、a077 已是真填空，其余题不变', () {
    final spec = unitSpecFor(4)!;
    expect(spec.allowedGames, contains('apply_fill'));
    final asset = File(
      'assets/pep/g3a/data/math-g3-unit04-apply-items.json',
    ).readAsStringSync();
    final json = jsonDecode(asset) as Map<String, dynamic>;
    final fills = [
      for (final i in json['items'] as List)
        if (i['itemType'] == 'math.apply_fill') i['id'],
    ];
    expect(fills, ['math.g3.v1.u04.a075', 'math.g3.v1.u04.a077']);
    final parsed = parseUnit01Items(asset, allowedGames: spec.allowedGames);
    expect(parsed, hasLength(78));
    expect(parsed.where((i) => i.isFill).map((i) => i.blanks), [
      ['1', '1', '2'],
      ['3', '3'],
    ]);
  });

  testWidgets('作答界面：未填完不能提交，答错可重试，答对锁定', (tester) async {
    final item = parseUnit01Items(_src(_fill()), allowedGames: _games).single;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Unit01Page(
            items: const [],
            applyItems: [item],
            startInApply: true,
            showConcepts: false,
          ),
        ),
      ),
    );
    expect(find.byKey(const Key('fill-0')), findsOneWidget);
    expect(find.byKey(const Key('fill-1')), findsOneWidget);
    // 未填完：点提交没有反馈。
    await tester.tap(find.byKey(const Key('fill-submit')));
    await tester.pump();
    expect(find.byKey(const Key('feedback')), findsNothing);
    await tester.enterText(find.byKey(const Key('fill-0')), '3');
    await tester.pump();
    await tester.tap(find.byKey(const Key('fill-submit')));
    await tester.pump();
    expect(find.byKey(const Key('feedback')), findsNothing);
    // 填错：翻出讲解，输入框仍在。
    await tester.enterText(find.byKey(const Key('fill-1')), '2');
    await tester.pump();
    await tester.tap(find.byKey(const Key('fill-submit')));
    await tester.pump();
    expect(find.text('视视：数一数。'), findsWidgets);
    expect(find.byKey(const Key('fill-1')), findsOneWidget);
    // 改对重试：锁定。
    await tester.enterText(find.byKey(const Key('fill-1')), '3');
    await tester.pump();
    await tester.tap(find.byKey(const Key('fill-submit')));
    await tester.pump();
    expect(find.byKey(const Key('fill-done-0')), findsOneWidget);
    expect(find.byKey(const Key('fill-0')), findsNothing);
  });
}
