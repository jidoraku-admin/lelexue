import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/unit01/judge.dart';
import 'package:lelexue_math/unit01/unit01_page.dart';
import 'package:material_ui/material_ui.dart';

// MA-46-b（A3）：练习随时可停，下次从上次的题号继续。
Unit01Item _item(String id) => Unit01Item(
  id: id,
  game: 'match_viewpoint',
  prompt: '题 $id',
  answer: '对',
  distractors: const ['错'],
);

void main() {
  final items = [
    _item('math.g3.v1.u01.k001'),
    _item('math.g3.v1.u01.k002'),
    _item('math.g3.v1.u01.k003'),
  ];

  testWidgets('从 initialIndex 续做，进下一题时回调位置', (tester) async {
    final seen = <int>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Unit01Page(
            items: items,
            showConcepts: false,
            initialIndex: 1,
            onPositionChanged: seen.add,
          ),
        ),
      ),
    );
    expect(find.textContaining('k002'), findsWidgets);
    await tester.tap(find.text('对').first);
    await tester.pump();
    await tester.tap(find.text('下一题'));
    await tester.pump();
    expect(seen, [2]);
  });

  testWidgets('越界的 initialIndex 夹到最后一题', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Unit01Page(items: items, showConcepts: false, initialIndex: 99),
        ),
      ),
    );
    expect(find.textContaining('k003'), findsWidgets);
  });
}
