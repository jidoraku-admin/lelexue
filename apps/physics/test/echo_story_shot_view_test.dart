// PH-206 分镜静帧接入核对（Refs #2859）：E*-S1/S2/S3 显示插画，其余镜头仍为占位。
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'support/echo_story_fixture.dart';
import 'package:lelexue_physics/story/race_story.dart';
import 'support/race_story_fixture.dart';

void main() {
  testWidgets('有插画的镜头显示 SVG 与字幕', (t) async {
    final shot = echoStory[0].shots[1];
    await t.pumpWidget(MaterialApp(home: Scaffold(body: StoryShotView(shot: shot))));
    expect(find.byType(SvgPicture), findsOneWidget);
    expect(find.text(shot.subtitle), findsOneWidget);
  });
  testWidgets('开场与收束镜头显示场景底图', (t) async {
    await t.pumpWidget(MaterialApp(home: Scaffold(body: StoryShotView(shot: echoStory[0].shots[0]))));
    expect(find.byType(SvgPicture), findsOneWidget);
    expect(find.text('占位 E1-S0'), findsNothing);
  });
  testWidgets('其他章节无插画的镜头仍为占位', (t) async {
    await t.pumpWidget(MaterialApp(home: Scaffold(body: StoryShotView(shot: raceStory[0].shots[0]))));
    expect(find.byType(SvgPicture), findsNothing);
    expect(find.text('占位 A1-S0'), findsOneWidget);
  });
  test('20 个镜头均对应分镜', () {
    final states = echoStory.expand((s) => s.shots).map((s) => s.state).toSet();
    expect(echoShotArt.length, 20);
    for (final k in echoShotArt.keys) {
      expect(states.contains(k), isTrue);
    }
  });
}
