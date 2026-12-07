import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/concept/k2_time_shots.dart';
import 'package:lelexue_physics/lamp/lamp_mascot.dart';
import 'package:lelexue_physics/story/race_story.dart';

void main() {
  test('K2 总长 48 秒，在 30–60 秒内', () {
    expect(k2TimeSegment.totalSeconds, 48);
  });

  test('状态名 S0–S4、END，字幕停留满足 0043', () {
    expect(k2TimeSegment.shots.map((s) => s.state).toList(),
        ['K2-S0', 'K2-S1', 'K2-S2', 'K2-S3', 'K2-S4', 'K2-END']);
    for (final s in k2TimeSegment.shots) {
      expect(s.seconds, greaterThanOrEqualTo(s.minSubtitleSeconds), reason: s.state);
    }
  });

  test('不出现答错灯态', () {
    for (final s in k2TimeSegment.shots) {
      expect(s.lamp, isNot(LampState.wrong));
    }
  });

  testWidgets('占位画面可渲染', (t) async {
    await t.pumpWidget(MaterialApp(home: Scaffold(body: StoryShotView(shot: k2TimeSegment.shots[3]))));
    expect(find.text('占位 K2-S3'), findsOneWidget);
  });
}
