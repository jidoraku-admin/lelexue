import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/ch01_boss_logic.dart';
import 'package:lelexue_physics/ch01_boss_questions.dart';
import 'package:lelexue_physics/core/uniform_motion.dart';
import 'package:lelexue_physics/p2_speed_questions.dart';
import 'package:lelexue_physics/p3_uniform_questions.dart';
import 'package:lelexue_physics/p4_frame_questions.dart';

// PH-110-c：P2–P4 与 Boss 题目数据文件与现有 Dart 常量逐题一致（常量在 PH-110-e 删除）。
List<Map<String, dynamic>> load(String f) {
  final bank = jsonDecode(File('assets/data/$f').readAsStringSync()) as Map<String, dynamic>;
  return (bank['items'] as List).cast<Map<String, dynamic>>();
}

List<String> optionTexts(Map<String, dynamic> it) =>
    (it['options'] as List).map((o) => (o as Map)['text'] as String).toList();

void common(List<Map<String, dynamic>> items, int firstId, String kp, String type) {
  for (var i = 0; i < items.length; i++) {
    expect(items[i]['id'], 'physics.g8.v1.u01.i${firstId + i}');
    expect(items[i]['knowledgePoints'], ['physics.g8.v1.u01.$kp']);
    expect(items[i]['itemType'], type);
    expect(items[i]['status'], 'draft');
    expect((items[i]['explanation'] as Map)['text'], isNotEmpty);
  }
}

void main() {
  test('P2：题干、参数、答案与 Dart 常量一致', () {
    final items = load('ch01-p2-speed.json');
    expect(items.length, p2SpeedQuestions.length);
    common(items, 201, 'k002', 'physics.speed_value');
    for (var i = 0; i < items.length; i++) {
      final q = p2SpeedQuestions[i];
      final p = items[i]['params'] as Map<String, dynamic>;
      expect((items[i]['stem'] as Map)['text'], q.prompt);
      expect((p['distanceM'] as num).toDouble(), q.distanceM);
      expect((p['timeS'] as num).toDouble(), q.timeS);
      final accepted = ((items[i]['answer'] as Map)['accepted'] as List).single as String;
      expect(q.judge(accepted).toString(), q.judge('${q.trueSpeedMps} m/s').toString());
    }
  });

  test('P3：index 与 classifyMotion 结果一致', () {
    final items = load('ch01-p3-uniform.json');
    expect(items.length, p3UniformQuestions.length);
    common(items, 301, 'k003', 'physics.motion_classify');
    for (var i = 0; i < items.length; i++) {
      final q = p3UniformQuestions[i];
      final p = items[i]['params'] as Map<String, dynamic>;
      expect((items[i]['stem'] as Map)['text'], q.prompt);
      expect((p['intervalS'] as num).toDouble(), q.intervalS);
      final cum = (p['cumulativeM'] as List).map((e) => (e as num).toDouble()).toList();
      expect(cum, q.cumulativeM);
      expect(optionTexts(items[i]), ['匀速', '变速']);
      final idx = (items[i]['answer'] as Map)['index'] as int;
      expect(idx, classifyMotion(cum) == MotionKind.uniform ? 0 : 1);
    }
  });

  test('P4：题干、选项、答案与 Dart 常量一致', () {
    final items = load('ch01-p4-frame.json');
    expect(items.length, p4FrameQuestions.length);
    common(items, 401, 'k004', 'physics.choice');
    for (var i = 0; i < items.length; i++) {
      final q = p4FrameQuestions[i];
      expect((items[i]['stem'] as Map)['text'], q.prompt);
      expect(optionTexts(items[i]), q.options);
      expect((items[i]['answer'] as Map)['index'], q.correctIndex);
    }
  });

  test('Boss：正式题 8 道与备用题 4 道逐题一致', () {
    final items = load('ch01-boss.json');
    expect(items.length, ch01BossQuestions.length + BossPoint.values.length);
    void check(Map<String, dynamic> it, BossQuestion q, String role) {
      expect(it['knowledgePoints'], ['physics.g8.v1.u01.k00${q.point.index + 1}']);
      expect(it['itemType'], 'physics.choice');
      expect(it['status'], 'draft');
      expect((it['params'] as Map)['role'], role);
      expect((it['stem'] as Map)['text'], q.prompt);
      expect(optionTexts(it), q.options);
      expect((it['answer'] as Map)['index'], q.correctIndex);
      expect((it['explanation'] as Map)['text'], q.explanation);
    }

    for (var i = 0; i < ch01BossQuestions.length; i++) {
      expect(items[i]['id'], 'physics.g8.v1.u01.i${501 + i}');
      check(items[i], ch01BossQuestions[i], 'main');
    }
    for (final p in BossPoint.values) {
      final it = items[ch01BossQuestions.length + p.index];
      expect(it['id'], 'physics.g8.v1.u01.i${601 + p.index}');
      check(it, ch01BossReserve[p]!, 'reserve');
    }
  });

  test('全部 id 唯一', () {
    final ids = [
      for (final f in ['ch01-p1-ruler', 'ch01-p2-speed', 'ch01-p3-uniform', 'ch01-p4-frame', 'ch01-boss'])
        ...load('$f.json').map((e) => e['id'] as String)
    ];
    expect(ids.toSet().length, ids.length);
  });
}
