// MA-64：竖式格可玩（例题、核对、提示不给答案、完成反馈）。
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/tools/tool_pages.dart';
import 'package:lelexue_math/units/unit_manifest.dart';
import 'package:material_ui/material_ui.dart';

Future<void> _fill(WidgetTester t, List<String> v) async {
  for (var i = 0; i < 4; i++) {
    await t.enterText(find.byKey(Key('grid-cell-$i')), v[i]);
  }
  await t.tap(find.byKey(const Key('grid-check')));
  await t.pump();
}

void main() {
  Future<void> open(WidgetTester t) => t.pumpWidget(
    MaterialApp(
      home: Scaffold(body: ToolPage(tool: unitSpecFor(4)!.tool!)),
    ),
  );

  testWidgets('有例题与四个数位格', (t) async {
    await open(t);
    expect(find.text('例题：358 + 267 = ?'), findsOneWidget);
    expect(find.byKey(const Key('grid-cell-3')), findsOneWidget);
  });

  testWidgets('填错给提示且不含答案，填对出完成反馈', (t) async {
    await open(t);
    await _fill(t, ['', '6', '2', '4']);
    final msg = t.widget<Text>(find.byKey(const Key('grid-msg'))).data!;
    expect(msg, contains('个位'));
    expect(msg, isNot(contains('625')));
    await _fill(t, ['', '6', '2', '5']);
    expect(find.textContaining('竖式完成'), findsOneWidget);
    await t.tap(find.byKey(const Key('grid-next')));
    await t.pump();
    expect(find.text('例题：1246 + 538 = ?'), findsOneWidget);
  });
}
