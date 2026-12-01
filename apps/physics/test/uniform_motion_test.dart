import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/core/uniform_motion.dart';
import 'package:lelexue_physics/p3_uniform_questions.dart';
import 'package:lelexue_physics/p4_frame_questions.dart';

void main() {
  group('匀速与变速判定（classifyMotion）', () {
    test('每段路程都相等为匀速', () {
      expect(classifyMotion([0, 150, 300, 450]), MotionKind.uniform);
    });
    test('小数数据的累加误差不影响匀速判定', () {
      expect(classifyMotion([0, 0.8, 1.6, 2.4, 3.2]), MotionKind.uniform);
    });
    test('路程增量不等为变速', () {
      expect(classifyMotion([0, 2, 5, 9, 14]), MotionKind.variable);
    });
    test('只有最后一段不等也判为变速', () {
      expect(classifyMotion([0, 3, 6, 9, 15]), MotionKind.variable);
    });
    test('少于两段时拒绝', () {
      expect(() => classifyMotion([0, 10]), throwsArgumentError);
    });
  });

  group('P3 题目', () {
    test('共 5 题，每题标准答案与数据一致', () {
      expect(p3UniformQuestions.length, 5);
      for (final q in p3UniformQuestions) {
        expect(q.judge(q.answer), isTrue);
        expect(q.judge(q.answer == MotionKind.uniform
            ? MotionKind.variable
            : MotionKind.uniform), isFalse);
      }
    });
    test('题目答案有匀速也有变速，不全是同一类', () {
      final kinds = p3UniformQuestions.map((q) => q.answer).toSet();
      expect(kinds, containsAll(MotionKind.values));
    });
    test('时间轴按等间隔生成', () {
      final q = p3UniformQuestions[1];
      expect([for (var i = 0; i < q.cumulativeM.length; i++) q.timeAt(i)],
          [0, 1, 2, 3, 4]);
    });
  });

  group('P4 题目', () {
    test('共 5 题，正确选项在范围内，且只有一个正确选项', () {
      expect(p4FrameQuestions.length, 5);
      for (final q in p4FrameQuestions) {
        expect(q.correctIndex, inInclusiveRange(0, q.options.length - 1));
        expect(q.judge(q.correctIndex), isTrue);
        for (var i = 0; i < q.options.length; i++) {
          if (i != q.correctIndex) expect(q.judge(i), isFalse);
        }
      }
    });
  });
}
