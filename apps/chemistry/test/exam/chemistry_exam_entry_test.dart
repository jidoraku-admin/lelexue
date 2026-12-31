import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/exam/chemistry_exam.dart';

void main() {
  test('考试课编号转应用内课编号', () {
    expect(chemistryExamLessonId('chemistry.g9.v1.u01.l1'), 'u01.l1');
    expect(chemistryExamLessonId('chemistry.g9.v1.u07.l12'), 'u07.l12');
    expect(chemistryExamLessonId('x'), isNull);
  });

  test('开放条件：全解锁恒开放；还差几课只提示', () {
    expect(chemistryExamReadiness(0).ready, isTrue);
    final r = chemistryExamReadiness(3);
    expect(r.ready, isFalse);
    expect(r.remainingLessons, 3);
    expect(chemistryExamReadiness(3, unlockAll: true).ready, isTrue);
  });
}
