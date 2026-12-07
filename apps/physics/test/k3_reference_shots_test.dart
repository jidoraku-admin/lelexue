import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/concept/k3_reference_shots.dart';
import 'package:lelexue_physics/lamp/lamp_mascot.dart';
import 'package:lelexue_physics/story/race_story.dart';

void main() {
  test('K3 总长 50 秒，在 30–60 秒内', () {
    expect(k3ReferenceSegment.totalSeconds, 50);
  });

  test('状态名 S0–S4、END，字幕停留满足 0043', () {
    expect(k3ReferenceSegment.shots.map((s) => s.state).toList(),
        ['K3-S0', 'K3-S1', 'K3-S2', 'K3-S3', 'K3-S4', 'K3-END']);
    for (final s in k3ReferenceSegment.shots) {
      expect(s.seconds, greaterThanOrEqualTo(s.minSubtitleSeconds), reason: s.state);
    }
  });

  test('不出现答错灯态', () {
    for (final s in k3ReferenceSegment.shots) {
      expect(s.lamp, isNot(LampState.wrong));
    }
  });

  testWidgets('占位画面可渲染', (t) async {
    await t.pumpWidget(MaterialApp(home: Scaffold(body: StoryShotView(shot: k3ReferenceSegment.shots[3]))));
    expect(find.text('占位 K3-S3'), findsOneWidget);
  });
}
