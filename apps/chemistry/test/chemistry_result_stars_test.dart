import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';
import 'package:lelexue_chemistry/slices/chemistry_result.dart';

Widget _app(int correct, int total) => MaterialApp(
  home: Scaffold(
    body: ChemistryResult(
      correct: correct,
      total: total,
      learnedCount: 1,
      guideLine: '加油',
    ),
  ),
);

int _filled(WidgetTester t) => t.widget<LxStars>(find.byType(LxStars)).count;

void main() {
  testWidgets('星级随正确率变化', (t) async {
    await t.pumpWidget(_app(6, 6));
    expect(_filled(t), 3);
    await t.pumpWidget(_app(4, 6));
    expect(_filled(t), 2);
    await t.pumpWidget(_app(3, 6));
    expect(_filled(t), 1);
    await t.pumpWidget(_app(0, 6));
    expect(_filled(t), 0);
  });

  testWidgets('向导语与成绩一致，按钮不再只写返回', (t) async {
    await t.pumpWidget(_app(6, 6));
    expect(find.textContaining('向导：加油'), findsOneWidget);
    await t.pumpWidget(_app(4, 6));
    expect(find.textContaining('向导：加油'), findsNothing);
    expect(find.textContaining('还有 2 处'), findsOneWidget);
    expect(find.text('回到课程'), findsOneWidget);
  });

  testWidgets('做完但 0 星：标题是肯定语，不写「别灰心」（S-76-g）', (t) async {
    await t.pumpWidget(_app(0, 6));
    expect(find.text('这一关还没过，再试一次'), findsOneWidget);
    expect(find.textContaining('别灰心'), findsNothing);
    await t.pumpWidget(_app(3, 6));
    expect(find.text('做成了，再练一练更好'), findsOneWidget);
  });
}
