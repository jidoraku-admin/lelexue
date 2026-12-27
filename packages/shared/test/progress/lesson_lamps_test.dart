import 'package:flutter_test/flutter_test.dart';
import 'package:shared/progress/lesson_lamps.dart';

void main() {
  LessonLampState j({
    bool l = false,
    bool p = false,
    bool d = false,
    bool hasDare = true,
  }) => judgeLessonLamps(
    LessonLampFacts(learned: l, practiced: p, dared: d, hasDare: hasDare),
  );

  test('现象①：学练闯事实齐全则三灯亮且完成，不会只亮学', () {
    final s = j(l: true, p: true, d: true);
    expect(s.lights, [true, true, true]);
    expect(s.status, LessonLampStatus.done);
  });

  test('现象②：课卡状态与单元计数同口径，闯没亮就不是已完成', () {
    final s = j(l: true, p: true, d: false);
    expect(s.status, LessonLampStatus.inProgress);
    expect(countDoneLessons([s]), 0);
    expect(countDoneLessons([j(l: true, p: true, d: true), s]), 1);
  });

  test('现象③：从没做过的课全灭，练不会反推点亮学', () {
    final fresh = j();
    expect(fresh.lights, [false, false, false]);
    expect(fresh.status, LessonLampStatus.notStarted);
    expect(fresh.allDone, isFalse);
    final onlyPractice = j(p: true);
    expect(onlyPractice.learn, isFalse);
    expect(onlyPractice.allDone, isFalse);
  });

  test('没有闯关的课：该灯不存在，其余全亮即完成', () {
    final s = j(l: true, p: true, hasDare: false);
    expect(s.lights, [true, true, false]);
    expect(s.applicableCount, 2);
    expect(s.allDone, isTrue);
  });

  test('没有任何灯的课不算完成', () {
    final s = judgeLessonLamps(
      const LessonLampFacts(
        learned: true,
        practiced: true,
        dared: true,
        hasLearn: false,
        hasPractice: false,
        hasDare: false,
      ),
    );
    expect(s.allDone, isFalse);
  });

  test('现象④：知识点 id 自检，物理现用的 .p2/.boss 形式会被服务端 400', () {
    expect(isServerAcceptableKnowledgePointId('physics.g8.v1.u01.k001'), isTrue);
    expect(isServerAcceptableKnowledgePointId('math.g3.v1.u04.k012'), isTrue);
    expect(isServerAcceptableKnowledgePointId('physics.g8.v1.u01.p2'), isFalse);
    expect(isServerAcceptableKnowledgePointId('physics.g8.v1.u01.boss'), isFalse);
    expect(isServerAcceptableKnowledgePointId(''), isFalse);
  });
}
