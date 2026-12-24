import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/fraction_page.dart';

void main() {
  testWidgets('题干写长条时画长条而不是圆', (t) async {
    await t.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: Center(child: FractionPie(parts: 4, filled: 1, bar: true)),
      ),
    );
    final p = t.widget<CustomPaint>(find.byKey(const Key('fraction-pie')));
    expect((p.painter as FractionPiePainter).bar, isTrue);
    expect(t.getSize(find.byKey(const Key('fraction-pie'))).width, 240);
  });
}
