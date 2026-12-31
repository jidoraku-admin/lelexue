import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared/widgets/widgets.dart';

Future<void> _pump(WidgetTester t, Size size, Widget card) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.resetPhysicalSize);
  await t.pumpWidget(MaterialApp(home: Scaffold(body: Center(child: SizedBox(width: size.width > 900 ? 900 : size.width, child: card)))));
}

void main() {
  for (final size in const [Size(360, 640), Size(1905, 840)]) {
    testWidgets('没考过：显示鼓励语和去考试按钮 $size', (t) async {
      var exam = 0;
      await _pump(t, size, VolumeDoneCard(subject: 'math', message: '本册学完啦！休息一下，看看远处吧。', examLabel: '去期末考试', onExam: () => exam++));
      expect(find.text('本册学完啦！休息一下，看看远处吧。'), findsOneWidget);
      expect(find.byKey(const Key('volume-done-score')), findsNothing);
      await t.tap(find.byKey(const Key('volume-done-exam')));
      expect(exam, 1);
      expect(t.takeException(), isNull);
    });

    testWidgets('已考过：显示成绩，主按钮换成换题重考 $size', (t) async {
      var retake = 0;
      await _pump(t, size, VolumeDoneCard(subject: 'math', message: '学完啦', examLabel: '去期末考试', onExam: () {}, score: 92, scoreLabel: '期末考试 92 分', onRetake: () => retake++));
      expect(find.text('期末考试 92 分'), findsOneWidget);
      expect(find.byKey(const Key('volume-done-exam')), findsNothing);
      await t.tap(find.byKey(const Key('volume-done-retake')));
      expect(retake, 1);
      expect(t.takeException(), isNull);
    });
  }
}
