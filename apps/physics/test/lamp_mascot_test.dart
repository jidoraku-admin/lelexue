import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/lamp/lamp_mascot.dart';

void main() {
  test('四态指示灯颜色互不相同且不含红色', () {
    final colors = LampState.values.map(lampIndicatorColor).toSet();
    expect(colors.length, 4);
    for (final c in colors) {
      expect(c.red > 200 && c.green < 120 && c.blue < 120, isFalse);
    }
  });

  test('答错与提示倾角不同，不只靠颜色', () {
    expect(lampTilt(LampState.wrong), isNot(lampTilt(LampState.hint)));
    expect(lampTilt(LampState.idle), 0);
  });

  testWidgets('四态均可渲染', (tester) async {
    for (final s in LampState.values) {
      await tester.pumpWidget(
          MaterialApp(home: Scaffold(body: LampMascot(state: s))));
      expect(find.byType(LampMascot), findsOneWidget);
    }
  });
}
