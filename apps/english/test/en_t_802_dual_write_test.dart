import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/content_entry.dart';
import 'package:lelexue_english/domain/level_run.dart';
import 'package:lelexue_english/domain/progress.dart';
import 'package:lelexue_english/domain/unit.dart';

/// EN-T-802 双写阶段：同一次首答，旧 pep 号和 v1 号各记一份；上传只用 v1；复习不重复登记。
Question _q(String id, String pep, List<String> v1) => Question(
  id: id,
  prompt: 'p',
  options: const ['a', 'b'],
  answer: 0,
  explanation: 'e',
  knowledgePointId: pep,
  knowledgePointIdsV1: v1,
);

void main() {
  const v1a = 'english.g3.v1.u01.k001';
  const v1b = 'english.g3.v1.u01.k002';
  final now = DateTime(2026, 12, 30, 10);

  Progress run({required bool allRight}) {
    final p = Progress();
    final qs = [
      for (var i = 0; i < 6; i++)
        _q('q$i', 'english.g3.pep.u01.k001', i.isEven ? [v1a] : [v1a, v1b]),
    ];
    p.recordAttempts('L1', [
      for (final q in qs)
        FirstAnswer(question: q, correct: allRight, stage: Stage.use),
    ], now);
    p.applyMastery(now);
    return p;
  }

  test('一次首答：旧号记一份，v1 每个标注点各记一份', () {
    final p = run(allRight: true);
    expect(p.attempts.length, 6);
    expect(p.attemptsV1.length, 9); // 6 题 + 其中 3 题多标了第二个点
    expect(p.attemptsV1.map((a) => a.knowledgePointId).toSet(), {v1a, v1b});
  });

  test('两套掌握结果一致：旧号的点与 v1 的点都 2★（v1b 只有 3 题，不够 5 题不算）', () {
    final p = run(allRight: true);
    expect(p.mastered.any((k) => k.endsWith('#2')), isTrue);
    expect(p.masteredV1.where((k) => k.contains(v1a)).isNotEmpty, isTrue);
    expect(p.masteredV1.where((k) => k.contains(v1b)), isEmpty);
  });

  test('上传队列只有 v1 编码', () {
    final p = run(allRight: true);
    expect(p.pendingAchievements, isNotEmpty);
    for (final m in p.pendingAchievements) {
      expect(kKnowledgeCodePattern.hasMatch(m.knowledgePointId), isTrue);
    }
  });

  test('复习各登记一套且互不重复：旧号 1 条、v1 1 条，界面读的 reviews 里没有 v1', () {
    final p = run(allRight: true);
    expect(p.reviews.map((r) => r.knowledgePointId), [
      'english.g3.pep.u01.k001',
    ]);
    expect(p.reviewsV1.map((r) => r.knowledgePointId), [v1a]);
  });

  test('进度 JSON 往返保留 v1 记录；旧进度里的旧号待上传成就读入时丢掉', () {
    final p = run(allRight: true);
    final back = Progress.fromJson(
      jsonDecode(jsonEncode(p.toJson())) as Map<String, dynamic>,
    );
    expect(back.attemptsV1.length, p.attemptsV1.length);
    expect(back.masteredV1, p.masteredV1);
    expect(back.reviewsV1.length, p.reviewsV1.length);
    final old = p.toJson();
    (old['pendingAchievements'] as List).add({
      'knowledgePointId': 'english.g3.pep.u01.k009',
      'level': 2,
      'achievedAt': now.toIso8601String(),
    });
    final loaded = Progress.fromJson(
      jsonDecode(jsonEncode(old)) as Map<String, dynamic>,
    );
    expect(
      loaded.pendingAchievements.every(
        (m) => kKnowledgeCodePattern.hasMatch(m.knowledgePointId),
      ),
      isTrue,
    );
  });
}
