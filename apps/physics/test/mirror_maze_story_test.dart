// PH-406 动画故事「镜子迷宫」：结构与视觉健康（0043）脚本化核对（Refs #5 #2699）。
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/story/mirror_maze_story.dart';

void main() {
  test('4 段，每段 50–60 秒（0043 第 4 条）', () {
    expect(mirrorMazeStory.length, 4);
    for (final s in mirrorMazeStory) {
      expect(s.totalSeconds, inInclusiveRange(50, 60), reason: s.id);
    }
  });

  test('段与任务行对应 M1–M4→PH-402–405', () {
    expect(mirrorMazeStory.map((s) => '${s.id}:${s.level}').toList(),
        ['M1:PH-402', 'M2:PH-403', 'M3:PH-404', 'M4:PH-405']);
  });

  test('闪烁与字幕：每镜至少 2 秒、字幕非空且不超 40 字、可按 4 字/秒读完', () {
    for (final s in mirrorMazeStory) {
      for (final sh in s.shots) {
        expect(sh.seconds, greaterThanOrEqualTo(2), reason: sh.state);
        expect(sh.subtitle.trim(), isNotEmpty, reason: sh.state);
        expect(sh.subtitle.length, lessThanOrEqualTo(40), reason: sh.state);
        expect(sh.seconds, greaterThanOrEqualTo(sh.minSubtitleSeconds),
            reason: sh.state);
      }
    }
  });

  test('状态名以段号开头，含 S0 与 END，且全局唯一', () {
    final ids = <String>{};
    for (final s in mirrorMazeStory) {
      expect(s.shots.first.state, '${s.id}-S0');
      expect(s.shots.last.state, '${s.id}-END');
      for (final sh in s.shots) {
        expect(sh.state.startsWith(s.id), isTrue);
        expect(ids.add(sh.state), isTrue, reason: sh.state);
      }
    }
  });
}
