import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/learn/learn_code_figure.dart';
import 'package:lelexue_physics/learn/learn_sim_ch01.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('读数文字与滑块位置严格对应', () {
    expect(rulerReadLine(52), contains('5.2 cm'));
    expect(rulerReadLine(52), contains('52 mm'));
    expect(rulerReadLine(0), contains('0.0 cm'));
    expect(rulerReadLine(100), contains('10.0 cm'));
  });

  testWidgets('code:ch01_ruler_read 画出尺与木块，拖滑块读数跟着变', (t) async {
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(body: learnCodeFigure('code:ch01_ruler_read')),
      ),
    );
    expect(find.byKey(const Key('ruler-read-canvas')), findsOneWidget);
    expect(find.textContaining('5.2 cm'), findsOneWidget);
    final slider = find.byKey(const Key('ruler-read-slider'));
    final w = t.widget<Slider>(slider);
    w.onChanged!(73);
    await t.pump();
    expect(find.textContaining('7.3 cm'), findsOneWidget);
    expect(find.textContaining('零刻线'), findsWidgets);
  });

  test('未登记的名字不抛错', () {
    expect(isCodeFigure('code:x'), isTrue);
    expect(isCodeFigure('art/ch01.svg'), isFalse);
    expect(learnCodeFigure('code:unknown'), isA<SizedBox>());
  });
}
