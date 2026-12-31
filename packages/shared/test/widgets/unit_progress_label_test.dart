import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/unit_progress_label.dart';

void main() {
  const cases = [
    (0, 3, '还没开始'),
    (2, 3, '已完成 2/3 课'),
    (3, 3, '已全部完成'),
  ];
  for (final w in [360.0, 390.0]) {
    for (final c in cases) {
      testWidgets('宽 $w：${c.$3}', (tester) async {
        tester.view.physicalSize = Size(w, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(MaterialApp(
          home: Scaffold(body: UnitProgressLabel(learned: c.$1, total: c.$2)),
        ));
        expect(find.text(c.$3), findsOneWidget);
        expect(find.bySemanticsLabel('单元进度，' + c.$3), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }
  test('边界：总数 0、超出总数', () {
    expect(unitProgressText(0, 0), '还没开始');
    expect(unitProgressText(5, 3), '已全部完成');
    expect(unitProgressText(-1, 3), '还没开始');
  });
}
