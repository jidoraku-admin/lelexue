import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/ch01_boss_questions.dart';
import 'package:lelexue_physics/core/uniform_motion.dart';
import 'package:lelexue_physics/data/question_bank.dart';
import 'package:lelexue_physics/p2_speed_questions.dart';
import 'package:lelexue_physics/p3_uniform_questions.dart';
import 'package:lelexue_physics/p4_frame_questions.dart';

// PH-110-c：P2–P4 与 Boss 题目数据文件与现有 Dart 常量逐题一致（常量在 PH-110-e 删除）。
void main() {
  const loader = QuestionBankLoader();
  QuestionBank load(String f) =>
      loader.parse(File('assets/data/$f').readAsStringSync());

  test('P2：题干、数值与答案与常量一致', () {
    final bank = load('ch01-p2-speed.json');
    expect(bank.items.length, p2SpeedQuestions.length);
    for (var i = 0; i < bank.items.length; i++) {
      final it = bank.items[i];
      final q = p2SpeedQuestions[i];
      expect(it.id, 'physics.g8.v1.u01.i${201 + i}');
      expect(it.stem, q.prompt);
      expect((it.params['distanceM'] as num).toDouble(), q.distanceM);
      expect((it.params['timeS'] as num).toDouble(), q.timeS);
      expect(it.judgeText('${q.trueSpeedMps} m/s'), isTrue);
      expect(it.judgeText('${q.trueSpeedMps * 3} m/s'), isFalse);
      expect(it.explanation, isNotEmpty);
    }
  });

  test('P3：数据、选项与答案与常量一致', () {
    final bank = load('ch01-p3-uniform.json');
    expect(bank.items.length, p3UniformQuestions.length);
    for (var i = 0; i < bank.items.length; i++) {
      final it = bank.items[i];
      final q = p3UniformQuestions[i];
      expect(it.id, 'physics.g8.v1.u01.i${301 + i}');
      expect(it.stem, q.prompt);
      expect((it.params['intervalS'] as num).toDouble(), q.intervalS);
      expect((it.params['cumulativeM'] as List).map((e) => (e as num).toDouble()),
          q.cumulativeM.map((e) => e.toDouble()));
      expect(it.options, ['匀速', '变速']);
      expect(it.correctIndex, it.computedMotionIndex);
      expect(it.correctIndex, q.answer == MotionKind.uniform ? 0 : 1);
      expect(it.explanation, isNotEmpty);
    }
  });

  test('P4：题干、选项与答案与常量一致', () {
    final bank = load('ch01-p4-frame.json');
    expect(bank.items.length, p4FrameQuestions.length);
    for (var i = 0; i < bank.items.length; i++) {
      final it = bank.items[i];
      final q = p4FrameQuestions[i];
      expect(it.id, 'physics.g8.v1.u01.i${401 + i}');
      expect(it.stem, q.prompt);
      expect(it.options, q.options);
      expect(it.correctIndex, q.correctIndex);
      expect(it.explanation, isNotEmpty);
    }
  });

  test('Boss：正式题与备用题与常量一致', () {
    final bank = load('ch01-boss.json');
    final formal = bank.items.take(ch01BossQuestions.length).toList();
    final reserve = bank.items.skip(ch01BossQuestions.length).toList();
    expect(bank.items.length, 12);
    for (var i = 0; i < formal.length; i++) {
      final q = ch01BossQuestions[i];
      expect(formal[i].id, 'physics.g8.v1.u01.i${501 + i}');
      expect(formal[i].stem, q.prompt);
      expect(formal[i].options, q.options);
      expect(formal[i].correctIndex, q.correctIndex);
      expect(formal[i].explanation, q.explanation);
      expect(formal[i].params['role'], isNull);
    }
    final points = ch01BossReserve.keys.toList();
    expect(reserve.length, points.length);
    for (var i = 0; i < reserve.length; i++) {
      final q = ch01BossReserve[points[i]]!;
      expect(reserve[i].id, 'physics.g8.v1.u01.i${601 + i}');
      expect(reserve[i].stem, q.prompt);
      expect(reserve[i].options, q.options);
      expect(reserve[i].correctIndex, q.correctIndex);
      expect(reserve[i].explanation, q.explanation);
      expect(reserve[i].params['role'], 'reserve');
    }
  });
}
