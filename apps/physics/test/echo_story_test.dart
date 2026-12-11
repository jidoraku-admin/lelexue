import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/story/echo_story.dart';

void main() {
  test('4 段，每段 50–60 秒（0043 第 4 条）', () {
    expect(echoStory.length, 4);
    for (final s in echoStory) {
      expect(s.totalSeconds, inInclusiveRange(50, 60), reason: s.id);
    }
    expect(echoStory.map((s) => s.totalSeconds).toList(), [54, 54, 56, 54]);
  });

  test('段与任务行对应 E1–E4→PH-201–204', () {
    expect(echoStory.map((s) => '${s.id}:${s.level}').toList(),
        ['E1:PH-201', 'E2:PH-202', 'E3:PH-203', 'E4:PH-204']);
  });

  test('镜头时长不少于字幕最短停留（0043 第 2 条）', () {
    for (final s in echoStory) {
      for (final sh in s.shots) {
        expect(sh.seconds, greaterThanOrEqualTo(sh.minSubtitleSeconds), reason: sh.state);
      }
    }
  });

  test('状态名以段号开头，含 S0 与 END', () {
    for (final s in echoStory) {
      expect(s.shots.first.state, '${s.id}-S0');
      expect(s.shots.last.state, '${s.id}-END');
      expect(s.shots.every((x) => x.state.startsWith(s.id)), isTrue);
    }
  });
}
