import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/story/race_story.dart';

void main() {
  test('5 段，每段 56–62 秒，总计 298 秒', () {
    expect(raceStory.length, 5);
    for (final s in raceStory) {
      expect(s.totalSeconds, inInclusiveRange(56, 62), reason: s.id);
    }
    expect(raceStory.fold(0, (a, s) => a + s.totalSeconds), 298);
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
