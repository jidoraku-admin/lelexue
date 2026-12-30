import 'package:flutter_test/flutter_test.dart';
import 'package:shared/progress/lesson_flow.dart';
import 'package:shared/progress/lesson_lamps.dart';
import 'package:shared/widgets/widgets.dart';

void main() {
  const all = [FlowStep.learn, FlowStep.practice, FlowStep.dare];

  test('UxLabels 叫法', () {
    expect(UxLabels.next, '下一步');
    expect(UxLabels.replay, '再来一次');
    expect(UxLabels.backToLesson, '回到课');
    expect(UxLabels.viewResult, '看结果');
    expect(UxLabels.relisten, '再听一遍');
    expect(UxLabels.practiceLocked(), '先学完再练');
    expect(UxLabels.challengeLocked(), '先练再闯');
    expect(UxLabels.nextLesson(), '下一课');
    expect(UxLabels.nextActivity('练'), '下一步：练');
  });

  test('学→练→闯逐步', () {
    FlowStep? opened;
    final r = resolveNext(
        steps: all, current: FlowStep.learn, openStep: (s) => opened = s);
    expect(r.label, '下一步：练');
    r.go!();
    expect(opened, FlowStep.practice);
    final r2 = resolveNext(
        steps: all, current: FlowStep.practice, openStep: (s) => opened = s);
    expect(r2.label, '下一步：闯');
  });

  test('跳过不存在的步骤', () {
    final r = resolveNext(
        steps: const [FlowStep.learn, FlowStep.dare], current: FlowStep.learn);
    expect(r.label, '下一步：闯');
    expect(r.go, isNull);
  });

  test('末步：有下一课 / 无下一课', () {
    var n = 0, b = 0;
    final r = resolveNext(
        steps: all,
        current: FlowStep.dare,
        openNextLesson: () => n++,
        back: () => b++);
    expect(r.label, '下一课');
    r.go!();
    expect([n, b], [1, 0]);
    final r2 = resolveNext(steps: all, current: FlowStep.dare, back: () => b++);
    expect(r2.label, '完成，回到课');
    r2.go!();
    expect(b, 1);
  });

  test('lampLockHint 与解锁函数', () {
    LessonLampState st(bool l, bool p, bool d, {bool hp = true}) =>
        judgeLessonLamps(LessonLampFacts(
            learned: l, practiced: p, dared: d, hasPractice: hp));
    final none = st(false, false, false);
    expect(practiceUnlocked(none), isFalse);
    expect(dareUnlocked(none), isFalse);
    expect(lampLockHint(none, tapping: LessonLampSlot.practice),
        '先学一学这一课，练习就开了');
    expect(lampLockHint(none, tapping: LessonLampSlot.dare), contains('闯关就开了'));
    final learned = st(true, false, false);
    expect(practiceUnlocked(learned), isTrue);
    expect(lampLockHint(learned, tapping: LessonLampSlot.practice), isNull);
    expect(lampLockHint(learned, tapping: LessonLampSlot.dare),
        '再把练习拿到 1 星，闯关就开了');
    final practiced = st(true, true, false);
    expect(dareUnlocked(practiced), isTrue);
    expect(lampLockHint(practiced, tapping: LessonLampSlot.dare), isNull);
    expect(dareUnlocked(st(true, false, false, hp: false)), isTrue);
    expect(dareUnlocked(none, unlockAll: true), isTrue);
    expect(lampLockHint(none, tapping: LessonLampSlot.dare, unlockAll: true),
        isNull);
    expect(lampLockHint(none, tapping: LessonLampSlot.learn), isNull);
  });
}
