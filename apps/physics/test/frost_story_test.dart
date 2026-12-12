import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/story/frost_story.dart';

void main() {
  test('4 段，每段 50–60 秒（0043 第 4 条）', () {
    expect(frostStory.length, 4);
    for (final s in frostStory) {
      expect(s.totalSeconds, inInclusiveRange(50, 60), reason: s.id);
    }
  });

  test('段与任务行对应 F1–F4，时长 54/56/56/58 秒', () {
    expect(frostStory.map((s) => '${s.id}:${s.level}').toList(),
        ['F1:PH-301', 'F2:PH-303', 'F3:PH-304', 'F4:PH-305']);
    expect(frostStory.map((s) => s.totalSeconds).toList(), [54, 56, 56, 58]);
  });

  test('镜头时长不少于字幕最短停留（0043 第 2 条）', () {
    for (final s in frostStory) {
      for (final sh in s.shots) {
        expect(sh.seconds, greaterThanOrEqualTo(sh.minSubtitleSeconds), reason: sh.state);
      }
    }
  });

  test('状态名以段号开头，含 S0 与 END', () {
    for (final s in frostStory) {
      expect(s.shots.first.state, '${s.id}-S0');
      expect(s.shots.last.state, '${s.id}-END');
      expect(s.shots.every((x) => x.state.startsWith(s.id)), isTrue);
    }
  });
}
