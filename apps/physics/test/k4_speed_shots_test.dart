import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/concept/k4_speed_shots.dart';
import 'package:lelexue_physics/lamp/lamp_mascot.dart';
import 'package:lelexue_physics/story/race_story.dart';

void main() {
  test('K4 总长 56 秒，在 30–60 秒内', () {
    expect(k4SpeedSegment.totalSeconds, 56);
  });

  test('状态名 S0–S4、END，字幕停留满足 0043', () {
    expect(k4SpeedSegment.shots.map((s) => s.state).toList(),
        ['K4-S0', 'K4-S1', 'K4-S2', 'K4-S3', 'K4-S4', 'K4-END']);
    for (final s in k4SpeedSegment.shots) {
      expect(s.seconds, greaterThanOrEqualTo(s.minSubtitleSeconds), reason: s.state);
    }
  });

  test('不出现答错灯态', () {
    for (final s in k4SpeedSegment.shots) {
      expect(s.lamp, isNot(LampState.wrong));
    }
  });

  testWidgets('占位画面可渲染', (t) async {
    await t.pumpWidget(MaterialApp(home: Scaffold(body: StoryShotView(shot: k4SpeedSegment.shots[3]))));
    expect(find.text('占位 K4-S3'), findsOneWidget);
  });
}
