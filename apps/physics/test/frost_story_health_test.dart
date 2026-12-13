// PH-306 视觉健康（0043）脚本化核对：雾凇工坊 4 段逐项（Refs #5 #2859）。
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/story/frost_story.dart';
import 'package:lelexue_physics/story/rest_reminder.dart';

void main() {
  test('闪烁：每镜至少 2 秒，镜头切换远小于每秒 3 次（0043 第 1 条）', () {
    for (final s in frostStory) {
      for (final sh in s.shots) {
        expect(sh.seconds, greaterThanOrEqualTo(2), reason: sh.state);
      }
    }
  });

  test('字幕：每镜非空、不超过 40 字，且按 4 字/秒可读完（0043 第 2 条）', () {
    for (final s in frostStory) {
      for (final sh in s.shots) {
        expect(sh.subtitle.trim(), isNotEmpty, reason: sh.state);
        expect(sh.subtitle.length, lessThanOrEqualTo(40), reason: sh.state);
        expect(sh.seconds, greaterThanOrEqualTo(sh.minSubtitleSeconds), reason: sh.state);
      }
    }
  });

  test('单段不超过 60 秒；镜头号唯一', () {
    final ids = <String>{};
    for (final s in frostStory) {
      expect(s.totalSeconds, lessThanOrEqualTo(60), reason: s.id);
      for (final sh in s.shots) {
        expect(ids.add(sh.state), isTrue, reason: '重复 ${sh.state}');
      }
    }
  });

  test('单段时长约 30–60 秒，4 段均在区间内（0043 第 4 条）', () {
    expect(frostStory.length, 4);
    for (final s in frostStory) {
      expect(s.totalSeconds, inInclusiveRange(30, 60), reason: s.id);
    }
  });

  test('休息提示：满约 20 分钟出现，可关闭（0043 第 5 条）', () {
    final r = PhysicsRestReminder();
    expect(r.shouldShow, isFalse);
    r.addStudyTime(const Duration(minutes: 20));
    expect(r.shouldShow, isTrue);
    r.dismiss();
    expect(r.shouldShow, isFalse);
  });
}
