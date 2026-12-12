import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/av_safety.dart';

void main() {
  test('闪烁超过每秒 3 次的动效被检出', () {
    final v = findFlashViolations(const [
      EffectSpec(name: 'crit', flashesPerSecond: 3),
      EffectSpec(name: 'boss', flashesPerSecond: 4),
    ]);
    expect(v, ['boss']);
  });
  test('运行时限频；未成年人模式更低', () {
    expect(allowedFlashRate(10), 3);
    expect(allowedFlashRate(10, minorMode: true), 1.5);
    expect(allowedFlashRate(1), 1);
  });
  test('20 分钟提示休息，关闭后重新计时，长间隔视为已休息', () {
    final r = RestReminder();
    r.addStudyTime(const Duration(minutes: 19));
    expect(r.shouldShow, false);
    r.addStudyTime(const Duration(minutes: 1));
    expect(r.shouldShow, true);
    r.dismiss();
    expect(r.shouldShow, false);
    r.addStudyTime(const Duration(minutes: 20));
    expect(r.shouldShow, true);
    r.addStudyTime(
      const Duration(minutes: 1),
      gap: const Duration(minutes: 10),
    );
    expect(r.shouldShow, false);
  });
  test('每天最多 5 个奖励弹窗，超出进收藏箱，跨天保留', () {
    final l = RewardPopupLimiter();
    for (var i = 0; i < 5; i++) {
      expect(l.offer('r$i'), true);
    }
    expect(l.offer('r5'), false);
    expect(l.collectionBox, ['r5']);
    l.newDay();
    expect(l.offer('r6'), true);
    expect(l.collectionBox, ['r5']);
  });
  test('讲解语音播放时压低背景音乐', () {
    expect(
      musicVolumeFor(base: defaultVolume, voicePlaying: true),
      lessThan(defaultVolume),
    );
    expect(
      musicVolumeFor(base: defaultVolume, voicePlaying: false),
      defaultVolume,
    );
  });
}
