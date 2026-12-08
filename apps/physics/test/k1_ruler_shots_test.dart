import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/concept/k1_ruler_shots.dart';
import 'package:lelexue_physics/lamp/lamp_mascot.dart';
import 'package:lelexue_physics/story/race_story.dart';

void main() {
  test('K1 总长 50 秒，在 30–60 秒内', () {
    expect(k1RulerSegment.totalSeconds, 50);
  });

  test('状态名 S0–S4、END，字幕停留满足 0043', () {
    expect(k1RulerSegment.shots.map((s) => s.state).toList(),
        ['K1-S0', 'K1-S1', 'K1-S2', 'K1-S3', 'K1-S4', 'K1-END']);
    for (final s in k1RulerSegment.shots) {
      expect(s.seconds, greaterThanOrEqualTo(s.minSubtitleSeconds), reason: s.state);
    }
  });

  test('不出现答错灯态', () {
    for (final s in k1RulerSegment.shots) {
      expect(s.lamp, isNot(LampState.wrong));
    }
  });

  testWidgets('占位画面可渲染', (t) async {
    await t.pumpWidget(MaterialApp(home: Scaffold(body: StoryShotView(shot: k1RulerSegment.shots[3]))));
    expect(find.text('占位 K1-S3'), findsOneWidget);
  });
}
