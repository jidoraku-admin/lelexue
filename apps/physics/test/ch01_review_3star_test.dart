import 'support/knowledge_fixture.dart';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/data/question_bank.dart';
import 'package:lelexue_physics/review/review_schedule_book.dart';
import 'package:lelexue_physics/review/review_session.dart';

// PH-113-c（物理-148）：间隔复习调度与 3★ spaced_review_pass 判定联调。
// 判定在数据平台（0031 第 2 条）；这里按 gamification §9.1 的口径，
// 用学科复习流程产生的作答记录，核对 mastery-rules/physics.json 的 3★ 规则可达。
final _k1 = kpNames('ch01').keys.elementAt(1 - 1);
final _k2 = kpNames('ch01').keys.elementAt(2 - 1);

class _Answer {
  _Answer(this.kp, this.day, this.correct);
  final String kp;
  final DateTime day;
  final bool correct;
}

/// §9.1：与该知识点上一次作答相隔 ≥ gap 个自然日且答对，计 1 次通过。
int _passes(List<_Answer> log, String kp, int gap) {
  final own = log.where((a) => a.kp == kp).toList()
    ..sort((a, b) => a.day.compareTo(b.day));
  var n = 0;
  for (var i = 1; i < own.length; i++) {
    if (own[i].correct && own[i].day.difference(own[i - 1].day).inDays >= gap) n++;
  }
  return n;
}

void main() {
  final rules = (jsonDecode(File('mastery-rules/physics.json').readAsStringSync())
          as Map<String, dynamic>)['rules'] as List<dynamic>;
  final rule3 = rules.cast<Map<String, dynamic>>().firstWhere((r) => r['level'] == 3);
  final bank = const QuestionBankLoader()
      .parse(File('assets/pep/g8a/data/ch01-review.json').readAsStringSync());
  final gap = rule3['reviewGapDays'] as int;
  final need = rule3['minCount'] as int;

  /// 在 [today] 做一次复习：全部答对（或全错），回写调度并追加作答记录。
  void review(PhysicsReviewBook book, List<_Answer> log, DateTime today,
      {bool right = true}) {
    final s = ReviewSelector(bank, names: kpNames('ch01')).build(book.planToday(today));
    for (final c in s.cards) {
      for (final _ in c.items) {
        log.add(_Answer(c.knowledgePointId, today, right));
      }
      book.recordReview(
          knowledgePointId: c.knowledgePointId,
          correct: right ? c.items.length : 0,
          total: c.items.length,
          today: today);
    }
  }

  test('physics.json 3★ 规则格式符合 §9.1：只用 spaced_review_pass、window=all', () {
    expect(rule3['metric'], 'spaced_review_pass');
    expect(rule3['threshold'], isNull);
    expect(rule3['window'], 'all');
    expect(gap, greaterThanOrEqualTo(1));
    expect(need, greaterThan(0));
  });

  test('按调度完成复习：第 3 次复习后累计通过次数达到 3★ 要求', () {
    final d0 = DateTime(2026, 12, 10);
    final book = PhysicsReviewBook()..registerMastered(_k1, d0);
    final log = [_Answer(_k1, d0, true)]; // 首次 2★ 当天的作答
    final days = [DateTime(2026, 12, 11), DateTime(2026, 12, 14), DateTime(2026, 12, 21)];
    final passAfter = <int>[];
    for (final d in days) {
      expect(book.planToday(d).knowledgePointIds, [_k1], reason: '$d 应到期');
      review(book, log, d);
      passAfter.add(_passes(log, _k1, gap));
    }
    // 间隔 1、3、7 天：只有后两次满足 ≥3 天的间隔。
    expect(passAfter, [0, 1, 2]);
    expect(passAfter.last, greaterThanOrEqualTo(need));
  });

  test('未到期不在今日任务里，当天复习不会凑出间隔复习通过', () {
    final d0 = DateTime(2026, 12, 10);
    final book = PhysicsReviewBook()..registerMastered(_k1, d0);
    expect(book.planToday(d0).knowledgePointIds, isEmpty);
    final log = [_Answer(_k1, d0, true)];
    review(book, log, d0);
    expect(log.length, 1);
    expect(book.scheduleOf(_k1)!.dueDay, DateTime(2026, 12, 11));
  });

  test('复习答错：回到第 1 档、该次不计通过，之后仍可达成 3★', () {
    final d0 = DateTime(2026, 12, 10);
    final book = PhysicsReviewBook()..registerMastered(_k1, d0);
    final log = [_Answer(_k1, d0, true)];
    review(book, log, DateTime(2026, 12, 11));
    review(book, log, DateTime(2026, 12, 14), right: false);
    expect(book.scheduleOf(_k1)!.intervalIndex, 0);
    expect(_passes(log, _k1, gap), 0);
    review(book, log, DateTime(2026, 12, 15)); // 与上次相隔 1 天，不够
    review(book, log, DateTime(2026, 12, 18)); // 相隔 3 天
    review(book, log, DateTime(2026, 12, 25)); // 相隔 7 天
    expect(_passes(log, _k1, gap), greaterThanOrEqualTo(need));
  });

  test('两个知识点互不影响：各自按自己的作答记录判定', () {
    final d0 = DateTime(2026, 12, 10);
    final book = PhysicsReviewBook()
      ..registerMastered(_k1, d0)
      ..registerMastered(_k2, DateTime(2026, 12, 11));
    final log = [_Answer(_k1, d0, true), _Answer(_k2, DateTime(2026, 12, 11), true)];
    for (final d in [DateTime(2026, 12, 12), DateTime(2026, 12, 15), DateTime(2026, 12, 22)]) {
      review(book, log, d);
    }
    expect(_passes(log, _k1, gap), 2);
    expect(_passes(log, _k2, gap), 2);
  });

  test('调度簿 JSON 往返后继续复习，进度不丢', () {
    final d0 = DateTime(2026, 12, 10);
    var book = PhysicsReviewBook()..registerMastered(_k1, d0);
    final log = [_Answer(_k1, d0, true)];
    review(book, log, DateTime(2026, 12, 11));
    book = PhysicsReviewBook.fromJson(book.toJson());
    review(book, log, DateTime(2026, 12, 14));
    review(book, log, DateTime(2026, 12, 21));
    expect(_passes(log, _k1, gap), greaterThanOrEqualTo(need));
  });
}
