import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/learn/practice_shell.dart';

// MA-185 ⑥：360 宽顶栏不再把「基础练习（1★）」截成省略号。
Future<void> _pump(WidgetTester t, double w) async {
  t.view.physicalSize = Size(w, 640);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    MaterialApp(
      home: PracticeShell(
        title: '基础练习（1★）',
        unitNo: 1,
        lessonNo: 1,
        body: SizedBox(),
        learn: Future.value(null),
        onLearned: _noop,
      ),
    ),
  );
}

void _noop() {}

void main() {
  testWidgets('360 宽只留关名', (t) async {
    await _pump(t, 360);
    expect(find.textContaining('基础练习 ·'), findsOneWidget);
    expect(find.textContaining('（1★）'), findsNothing);
  });
  testWidgets('390 宽保留星级', (t) async {
    await _pump(t, 390);
    expect(find.textContaining('基础练习（1★） ·'), findsOneWidget);
  });
}
