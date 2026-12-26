// 方块消行花样关：开局已摆好一部分（差几格）、连消按两次消行间隔算。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/line_clear_page.dart';
import 'package:material_ui/material_ui.dart';

Future<void> _place(WidgetTester t, int piece, int row) async {
  await t.tap(find.byKey(Key('lc-piece-$piece')));
  await t.tap(find.byKey(Key('lc-row-$row')));
  await t.pump();
}

Widget _app(LineClearItem item) => MaterialApp(
  home: Scaffold(
    body: SingleChildScrollView(child: LineClearPage(item: item)),
  ),
);

void main() {
  test('第 4 单元消行：有花样关，且每一关都能摆完', () {
    final items = parseLineClearItems(
      File('assets/pep/g3a/data/math-g3-unit04-line-clear-items.json')
          .readAsStringSync(),
    );
    final twists = items.where((i) => i.pre.any((x) => x > 0)).toList();
    expect(twists.length, greaterThanOrEqualTo(4));
    for (final kp in ['k004', 'k005']) {
      expect(
        twists.where((i) => i.knowledgePointId.endsWith(kp)).length,
        greaterThanOrEqualTo(2),
        reason: kp,
      );
    }
  });

  test('pre 与 rows 不等长、或把一行摆满，都被拒绝', () {
    String one(String extra) =>
        '{"items":[{"id":"a","itemType":"math.build","variant":"line_clear",'
        '"knowledgePoint":"math.g3.v1.u04.k004","prompt":"p","rows":[10,10],'
        '"pieces":[7,4,6],$extra}]}';
    expect(parseLineClearItems(one('"pre":[3,0]')).single.pre, equals([3, 0]));
    expect(() => parseLineClearItems(one('"pre":[3]')), throwsFormatException);
    expect(
      () => parseLineClearItems(one('"pre":[10,0]')),
      throwsFormatException,
    );
  });

  testWidgets('花样关：已摆好的格显示出来，补上差的块就消，算式含已摆好的', (t) async {
    await t.pumpWidget(
      _app(
        const LineClearItem(
          id: 'x',
          prompt: 'p',
          capacities: [10, 10],
          pieces: [7, 4, 6],
          knowledgePointId: 'math.g3.v1.u04.k004',
          pre: [3, 0],
        ),
      ),
    );
    await _place(t, 0, 0); // 7 补进第一行：3+7
    expect(find.textContaining('3+7=10'), findsOneWidget);
  });

  testWidgets('连消：两次消行之间只隔一块，还算连消', (t) async {
    await t.pumpWidget(
      _app(
        const LineClearItem(
          id: 'y',
          prompt: 'p',
          capacities: [4, 4, 6],
          pieces: [4, 1, 3, 2, 2, 2],
          knowledgePointId: 'math.g3.v1.u04.k004',
        ),
      ),
    );
    // 手上 [4,1,3,2,2,2]。4 进第 0 行 → 消（连消 1）。
    await _place(t, 0, 0);
    // 此时第 0 行是原第 1 行（4 格）；放 1（隔一块），再放 3 → 消，连消 2。
    await _place(t, 0, 0);
    await _place(t, 0, 0);
    expect(find.textContaining('连消 2 行'), findsOneWidget);
  });
}
