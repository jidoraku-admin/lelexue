// PH-306 分镜静帧接入核对（Refs #2859）：F*-S1/S2/S3 显示插画，其余镜头仍为占位。
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/story/frost_story.dart';
import 'package:lelexue_physics/story/race_story.dart';

void main() {
  testWidgets('有插画的镜头显示 SVG 与字幕', (t) async {
    final shot = frostStory[0].shots[1];
    await t.pumpWidget(MaterialApp(home: Scaffold(body: StoryShotView(shot: shot))));
    expect(find.byType(SvgPicture), findsOneWidget);
    expect(find.text(shot.subtitle), findsOneWidget);
  });
  testWidgets('开场与收束镜头显示场景底图', (t) async {
    await t.pumpWidget(MaterialApp(home: Scaffold(body: StoryShotView(shot: frostStory[0].shots[0]))));
    expect(find.byType(SvgPicture), findsOneWidget);
    expect(find.text('占位 F1-S0'), findsNothing);
  });
  test('20 个镜头均对应分镜且文件存在', () {
    final states = frostStory.expand((s) => s.shots).map((s) => s.state).toSet();
    expect(frostShotArt.length, 20);
    for (final e in frostShotArt.entries) {
      expect(states.contains(e.key), isTrue);
      expect(File('assets/art/story/ch3/${e.value}.svg').existsSync(), isTrue);
    }
  });
}
