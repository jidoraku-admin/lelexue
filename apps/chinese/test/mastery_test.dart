import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/domain/mastery.dart';

/// CH-15-c：经验、等级、掌握判定，直接读真实规则文件。
void main() {
  Map<String, dynamic> load(String n) =>
      jsonDecode(File('mastery-rules/$n').readAsStringSync())
          as Map<String, dynamic>;
  final m = ChineseMastery.fromJson(
    load('chinese.json'),
    load('chinese-xp.json'),
  );
  const ok = AnswerRecord(correct: true);
  const bad = AnswerRecord(correct: false);
  const app = AnswerRecord(correct: true, application: true);
  const appBad = AnswerRecord(correct: false, application: true);

  KnowledgeState feed(KnowledgeState s, List<AnswerRecord> xs) {
    for (final a in xs) {
      s = m.recordAnswer(s, a).state;
    }
    return s;
  }

  test('★1：5 题 4 对（80%）达成，得 20 经验；不足 5 题不达成', () {
    final s = feed(const KnowledgeState(), [ok, ok, ok, ok]);
    expect(s.stars, 0);
    final u = m.recordAnswer(s, bad);
    expect(u.state.stars, 1);
    expect(u.newStars, [1]);
    expect(u.xpGained, 20);
  });

  test('★1：正确率不足 80% 不达成', () {
    final s = feed(const KnowledgeState(), [ok, ok, ok, bad, bad]);
    expect(s.stars, 0);
  });

  test('已达星级不重复得经验', () {
    final s = feed(const KnowledgeState(), [ok, ok, ok, ok, ok]);
    expect(s.stars, 1);
    final u = m.recordAnswer(s, ok);
    expect(u.xpGained, 0);
    expect(u.newStars, isEmpty);
  });

  test('★2：只看最近 6 道运用题，6 题须 ≥85%（即全对）；得 30 经验', () {
    var s = feed(const KnowledgeState(), [ok, ok, ok, ok, ok]);
    s = feed(s, [appBad, app, app, app, app, app]);
    expect(s.stars, 1, reason: '最近 6 题 5/6 < 85%');
    final u = m.recordAnswer(s, app);
    expect(u.state.stars, 2);
    expect(u.xpGained, 30);
  });

  test('基础题不计入 ★2 的运用题窗口', () {
    var s = feed(const KnowledgeState(), [ok, ok, ok, ok, ok]);
    s = feed(s, [app, app, app, app, app, ok, ok]);
    expect(s.stars, 1);
  });

  test('未达 ★1 时不会跳级判 ★2', () {
    final s = feed(const KnowledgeState(), [
      appBad,
      appBad,
      app,
      app,
      app,
      app,
      app,
      app,
    ]);
    expect(s.stars, 0, reason: '总正确率 75% 未达 ★1，最近 6 道运用题虽全对也不判 ★2');
  });

  test('一次更新可连升两级，经验相加', () {
    const t = KnowledgeState(answers: [app, app, app, app, app]);
    final u = m.recordAnswer(t, app);
    expect(u.newStars, [1, 2]);
    expect(u.xpGained, 50);
  });

  test('★3：间隔 ≥7 天的复习通过 2 次；间隔不足不计次；失败不扣星', () {
    final s = feed(const KnowledgeState(), [
      ok,
      ok,
      ok,
      ok,
      ok,
      app,
      app,
      app,
      app,
      app,
      app,
    ]);
    expect(s.stars, 2);
    final t0 = DateTime.utc(2026, 12, 1);
    var u = m.recordReview(s, passed: true, at: t0);
    expect(u.state.reviewPassTimes.length, 1);
    u = m.recordReview(
      u.state,
      passed: true,
      at: t0.add(const Duration(days: 3)),
    );
    expect(u.state.reviewPassTimes.length, 1, reason: '间隔不足');
    u = m.recordReview(
      u.state,
      passed: false,
      at: t0.add(const Duration(days: 8)),
    );
    expect(u.state.stars, 2);
    u = m.recordReview(
      u.state,
      passed: true,
      at: t0.add(const Duration(days: 8)),
    );
    expect(u.state.stars, 3);
    expect(u.xpGained, 50);
    final after = m.recordReview(
      u.state,
      passed: false,
      at: t0.add(const Duration(days: 20)),
    );
    expect(after.state.stars, 3);
  });

  test('星级只升不降：之后答错不影响', () {
    var s = feed(const KnowledgeState(), [ok, ok, ok, ok, ok]);
    s = feed(s, [bad, bad, bad, bad, bad, bad]);
    expect(s.stars, 1);
  });

  test('等级：门槛边界与满级', () {
    expect(m.levelFor(0), 1);
    expect(m.levelFor(99), 1);
    expect(m.levelFor(100), 2);
    expect(m.levelFor(249), 2);
    expect(m.levelFor(250), 3);
    expect(m.levelFor(1000), 6);
    expect(m.levelFor(99999), 6);
    expect(m.xpToNextLevel(0), 100);
    expect(m.xpToNextLevel(120), 130);
    expect(m.xpToNextLevel(1000), isNull);
  });

  test('经验只来自星级：没有新星级就没有经验', () {
    final u = m.recordAnswer(const KnowledgeState(), ok);
    expect(u.xpGained, 0);
    expect(u.newStars, isEmpty);
  });
}
