import 'package:flutter_test/flutter_test.dart';
import 'package:shared/core/subject_code.dart';
import 'package:shared/growth/lesson_index.dart';
import 'package:shared/progress/resume_target.dart';

void main() {
  const lessons = [
    LessonRef(unitNo: 1, lessonNo: 1, name: '甲', kpIds: ['k1']),
    LessonRef(unitNo: 1, lessonNo: 2, name: '乙', kpIds: ['k2', 'k3']),
    LessonRef(unitNo: 2, lessonNo: 1, name: '丙'),
  ];
  final index = LessonIndex({SubjectCode.math: lessons});

  test('总课数按课算，不是知识点数', () {
    expect(index.total(SubjectCode.math), 3);
    expect(index.total(SubjectCode.english), 0);
  });

  test('已学课：挂的知识点全部学会才算；学科自己报的已学课取并集', () {
    expect(index.learnedKeys(SubjectCode.math, {'k1', 'k2'}), {'1-1'});
    expect(index.learnedKeys(SubjectCode.math, {'k1', 'k2', 'k3'}), {
      '1-1',
      '1-2',
    });
    expect(
      index.learnedKeys(SubjectCode.math, {'k1'}, extra: {'2-1'}),
      {'1-1', '2-1'},
    );
  });

  test('知识点找所在课，找不到为 null', () {
    expect(index.lessonOfKp(SubjectCode.math, 'k3')?.name, '乙');
    expect(index.lessonOfKp(SubjectCode.math, 'zz'), isNull);
    expect(index.lesson(SubjectCode.math, 2, 1)?.name, '丙');
  });

  test('ResumeRequest：取走即清空，只对同一科目有效', () {
    ResumeRequest.clear();
    ResumeRequest.set(
      const ResumeTarget(subject: 'math', unitNo: 2, lessonNo: 1),
    );
    expect(ResumeRequest.take('english'), isNull);
    final t = ResumeRequest.take('math');
    expect(t?.unitNo, 2);
    expect(t?.lessonNo, 1);
    expect(ResumeRequest.take('math'), isNull);
  });
}
