import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/concept/k6_incline_shots.dart';
import 'package:lelexue_physics/lamp/lamp_mascot.dart';
import 'package:lelexue_physics/story/race_story.dart';

void main() {
  test('K6 总长 58 秒，在 30–60 秒内', () {
    expect(k6InclineSegment.totalSeconds, 58);
  });

  test('状态名 S0–S4、END，字幕停留满足 0043', () {
    expect(k6InclineSegment.shots.map((s) => s.state).toList(),
        ['K6-S0', 'K6-S1', 'K6-S2', 'K6-S3', 'K6-S4', 'K6-END']);
    for (final s in k6InclineSegment.shots) {
      expect(s.seconds, greaterThanOrEqualTo(s.minSubtitleSeconds), reason: s.state);
    }
  });

  test('不出现答错灯态', () {
    for (final s in k6InclineSegment.shots) {
      expect(s.lamp, isNot(LampState.wrong));
    }
  });

  testWidgets('占位画面可渲染', (t) async {
    await t.pumpWidget(MaterialApp(home: Scaffold(body: StoryShotView(shot: k6InclineSegment.shots[3]))));
    expect(find.text('占位 K6-S3'), findsOneWidget);
  });
}
