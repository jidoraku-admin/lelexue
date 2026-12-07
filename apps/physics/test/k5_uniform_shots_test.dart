import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/concept/k5_uniform_shots.dart';
import 'package:lelexue_physics/lamp/lamp_mascot.dart';
import 'package:lelexue_physics/story/race_story.dart';

void main() {
  test('K5 总长 56 秒，在 30–60 秒内', () {
    expect(k5UniformSegment.totalSeconds, 56);
  });

  test('状态名 S0–S4、END，字幕停留满足 0043', () {
    expect(k5UniformSegment.shots.map((s) => s.state).toList(),
        ['K5-S0', 'K5-S1', 'K5-S2', 'K5-S3', 'K5-S4', 'K5-END']);
    for (final s in k5UniformSegment.shots) {
      expect(s.seconds, greaterThanOrEqualTo(s.minSubtitleSeconds), reason: s.state);
    }
  });

  test('不出现答错灯态', () {
    for (final s in k5UniformSegment.shots) {
      expect(s.lamp, isNot(LampState.wrong));
    }
  });

  testWidgets('占位画面可渲染', (t) async {
    await t.pumpWidget(MaterialApp(home: Scaffold(body: StoryShotView(shot: k5UniformSegment.shots[3]))));
    expect(find.text('占位 K5-S3'), findsOneWidget);
  });
}
