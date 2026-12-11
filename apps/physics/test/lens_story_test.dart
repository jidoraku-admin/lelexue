import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/story/lens_story.dart';

void main() {
  test('4 段，每段 50–60 秒（0043 第 4 条）', () {
    expect(lensStory.length, 4);
    for (final s in lensStory) {
      expect(s.totalSeconds, inInclusiveRange(50, 60), reason: s.id);
    }
  });

  test('段与任务行对应 L1–L4→PH-501–504', () {
    expect(lensStory.map((s) => '${s.id}:${s.level}').toList(),
        ['L1:PH-501', 'L2:PH-502', 'L3:PH-503', 'L4:PH-504']);
  });

  test('镜头时长不少于字幕最短停留（0043 第 2 条）', () {
    for (final s in lensStory) {
      for (final sh in s.shots) {
        expect(sh.seconds, greaterThanOrEqualTo(sh.minSubtitleSeconds), reason: sh.state);
      }
    }
  });

  test('状态名以段号开头，含 S0 与 END', () {
    for (final s in lensStory) {
      expect(s.shots.first.state, '${s.id}-S0');
      expect(s.shots.last.state, '${s.id}-END');
      expect(s.shots.every((x) => x.state.startsWith(s.id)), isTrue);
    }
  });
}
