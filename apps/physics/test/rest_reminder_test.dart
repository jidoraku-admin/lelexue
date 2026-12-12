import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/story/rest_reminder.dart';

void main() {
  test('满 20 分钟提示，关闭后重新累计', () {
    final r = PhysicsRestReminder();
    r.addStudyTime(const Duration(minutes: 19));
    expect(r.shouldShow, isFalse);
    r.addStudyTime(const Duration(minutes: 1));
    expect(r.shouldShow, isTrue);
    r.dismiss();
    expect(r.shouldShow, isFalse);
    r.addStudyTime(const Duration(minutes: 20));
    expect(r.shouldShow, isTrue);
  });

  test('间隔超过 5 分钟视为已休息并清零', () {
    final r = PhysicsRestReminder();
    r.addStudyTime(const Duration(minutes: 15));
    r.addStudyTime(const Duration(minutes: 1), gap: const Duration(minutes: 6));
    r.addStudyTime(const Duration(minutes: 4));
    expect(r.shouldShow, isFalse);
  });
}
