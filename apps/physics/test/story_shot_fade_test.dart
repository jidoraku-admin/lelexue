// PH-206 / PH-306 视觉健康（0043）：分镜静帧切换渐变 ≥ 0.5 秒（Refs #2859）。
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/story/echo_story.dart';
import 'package:lelexue_physics/story/frost_story.dart';
import 'package:lelexue_physics/story/race_story.dart';

void main() {
  testWidgets('分镜静帧切换使用 ≥0.5 秒渐变', (t) async {
    final shots = echoStory[0].shots;
    await t.pumpWidget(MaterialApp(home: Scaffold(body: StoryShotView(shot: shots[1]))));
    final sw = t.widget<AnimatedSwitcher>(find.byType(AnimatedSwitcher));
    expect(sw.duration.inMilliseconds, greaterThanOrEqualTo(500));
    await t.pumpAndSettle();
  });
  testWidgets('第三章分镜静帧切换使用 ≥0.5 秒渐变', (t) async {
    await t.pumpWidget(MaterialApp(home: Scaffold(body: StoryShotView(shot: frostStory[0].shots[1]))));
    final sw = t.widget<AnimatedSwitcher>(find.byType(AnimatedSwitcher));
    expect(sw.duration.inMilliseconds, greaterThanOrEqualTo(500));
    await t.pumpAndSettle();
  });
}
