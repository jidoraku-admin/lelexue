import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/story/gem_story.dart';

void main() {
  test('4 段，每段 50–60 秒（0043 第 4 条）', () {
    expect(gemStory.length, 4);
    for (final s in gemStory) {
      expect(s.totalSeconds, inInclusiveRange(50, 60), reason: s.id);
    }
  });

  test('段与任务行对应 M1–M4', () {
    expect(gemStory.map((s) => '${s.id}:${s.level}').toList(),
        ['M1:PH-601', 'M2:PH-602', 'M3:PH-603', 'M4:PH-605']);
  });

  test('镜头时长不少于字幕最短停留（0043 第 2 条）', () {
    for (final s in gemStory) {
      for (final sh in s.shots) {
        expect(sh.seconds, greaterThanOrEqualTo(sh.minSubtitleSeconds), reason: sh.state);
      }
    }
  });

  test('状态名以段号开头，含 S0 与 END', () {
    for (final s in gemStory) {
      expect(s.shots.first.state, '${s.id}-S0');
      expect(s.shots.last.state, '${s.id}-END');
      expect(s.shots.every((x) => x.state.startsWith(s.id)), isTrue);
    }
  });
}
