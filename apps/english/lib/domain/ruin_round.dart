/// 遗迹修复（WBS 8.7，英语-30）：间隔复习的呈现形式，回合逻辑。
///
/// 依据 docs/product/english-mechanic-classification.md（模板，由复习队列驱动）
/// 与 features §4：每个到期知识点是一处遗迹，答题即修复；一处遗迹的正确率
/// ≥ 80% 视为修复成功，并交给 [ReviewSchedule.review] 得到新的复习日。
/// 每日题量不超过 [spacedReviewDailyCap]，超出的遗迹整处顺延（不拆开）。
/// 复习每题只答一次，不重试，保持「短而快」；未选/越界不计作答错。
library;

import 'judge_choose.dart';
import 'judge_listen_choose.dart' show JudgeVerdict;
import 'spaced_review.dart';

/// 一道复习题（选择题形式）。
class RuinQuestion {
  const RuinQuestion({
    required this.id,
    required this.answerIndex,
    required this.optionCount,
  });
  final String id;
  final int answerIndex;
  final int optionCount;
}

/// 一处遗迹：对应一个知识点及其复习题。
class Ruin {
  const Ruin({required this.schedule, required this.questions});
  final ReviewSchedule schedule;
  final List<RuinQuestion> questions;
  String get knowledgePointId => schedule.knowledgePointId;
}

class RuinResult {
  const RuinResult({
    required this.knowledgePointId,
    required this.correct,
    required this.total,
    required this.repaired,
    required this.next,
    required this.wrongQuestionIds,
  });
  final String knowledgePointId;
  final int correct;
  final int total;
  final bool repaired;
  final ReviewSchedule next;
  final List<String> wrongQuestionIds;
}

class RuinRound {
  /// 只取题数 > 0 的遗迹；按顺序累计题数，放不下的遗迹及其后的顺延。
  factory RuinRound(List<Ruin> ruins, {int cap = spacedReviewDailyCap}) {
    final taken = <Ruin>[];
    var used = 0;
    var overflow = 0;
    for (final r in ruins.where((r) => r.questions.isNotEmpty)) {
      if (overflow == 0 && used + r.questions.length <= cap) {
        taken.add(r);
        used += r.questions.length;
      } else {
        overflow++;
      }
    }
    return RuinRound._(taken, overflow);
  }

  RuinRound._(this.ruins, this.overflow)
    : _correct = List.filled(ruins.length, 0),
      _wrong = [for (final _ in ruins) <String>[]];

  final List<Ruin> ruins;

  /// 因每日上限顺延的遗迹数。
  final int overflow;
  final List<int> _correct;
  final List<List<String>> _wrong;
  int _ruin = 0;
  int _q = 0;

  bool get finished => _ruin >= ruins.length;
  int get totalQuestions => ruins.fold(0, (s, r) => s + r.questions.length);
  Ruin? get currentRuin => finished ? null : ruins[_ruin];
  RuinQuestion? get currentQuestion =>
      finished ? null : ruins[_ruin].questions[_q];

  /// 提交当前题的选择；未选或题目不合格（invalid）不推进。
  JudgeVerdict submit(int? chosen) {
    final q = currentQuestion;
    if (q == null) return JudgeVerdict.invalid;
    final j = judgeChoose(
      answerIndex: q.answerIndex,
      chosen: chosen,
      optionCount: q.optionCount,
    );
    if (j.verdict == JudgeVerdict.invalid) return j.verdict;
    if (j.verdict == JudgeVerdict.correct) {
      _correct[_ruin]++;
    } else {
      _wrong[_ruin].add(q.id);
    }
    if (++_q >= ruins[_ruin].questions.length) {
      _ruin++;
      _q = 0;
    }
    return j.verdict;
  }

  /// 本轮结束后的各遗迹结果与新调度；未结束时返回空。
  List<RuinResult> results(DateTime today) {
    if (!finished) return const [];
    final out = <RuinResult>[];
    for (var i = 0; i < ruins.length; i++) {
      final total = ruins[i].questions.length;
      out.add(
        RuinResult(
          knowledgePointId: ruins[i].knowledgePointId,
          correct: _correct[i],
          total: total,
          repaired: _correct[i] / total >= spacedReviewPassRate,
          next: ruins[i].schedule.review(
            correct: _correct[i],
            total: total,
            today: today,
          ),
          wrongQuestionIds: List.unmodifiable(_wrong[i]),
        ),
      );
    }
    return out;
  }
}
