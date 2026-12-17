import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'support/race_story_fixture.dart';
import 'package:lelexue_physics/story/race_story.dart';

void main() {
  test('5 段，每段 56–62 秒，总计 298 秒', () {
    expect(raceStory.length, 5);
    for (final s in raceStory) {
      expect(s.totalSeconds, inInclusiveRange(56, 62), reason: s.id);
    }
    expect(raceStory.fold(0, (a, s) => a + s.totalSeconds), 298);
  });

  // PH-114-d 验收：章节线索与关卡一致（分镜第 1 节表：A1/A2→P1，A3→P2，A4→P3，A5→P4）。
  test('验收：段与关卡对应 A1/A2→P1、A3→P2、A4→P3、A5→P4', () {
    expect(raceStory.map((s) => '${s.id}:${s.level}').toList(),
        ['A1:P1', 'A2:P1', 'A3:P2', 'A4:P3', 'A5:P4']);
  });

  test('验收：A3 数值与题库口径一致（0.90 m、3.0 s、0.30 m/s）', () {
    final text = raceStory[2].shots.map((x) => x.scene + x.subtitle).join();
    expect(text, allOf(contains('0.90'), contains('3.0'), contains('0.30')));
  });

  test('镜头时长不少于字幕最短停留（0043）', () {
    for (final s in raceStory) {
      for (final sh in s.shots) {
        expect(sh.seconds, greaterThanOrEqualTo(sh.minSubtitleSeconds), reason: sh.state);
      }
    }
  });

  test('状态名以段号开头，含 S0 与 END', () {
    for (final s in raceStory) {
      expect(s.shots.first.state, '${s.id}-S0');
      expect(s.shots.last.state, '${s.id}-END');
      expect(s.shots.every((x) => x.state.startsWith(s.id)), isTrue);
    }
  });

  testWidgets('占位画面可渲染', (t) async {
    await t.pumpWidget(MaterialApp(home: Scaffold(body: StoryShotView(shot: raceStory[0].shots[0]))));
    expect(find.text('占位 A1-S0'), findsOneWidget);
  });
}
