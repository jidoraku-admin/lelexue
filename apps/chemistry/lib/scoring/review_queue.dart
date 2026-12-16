import '../content/question.dart';
import 'chemistry_scoring.dart';
import 'review_schedule.dart';
import 'review_selection.dart';

/// 当前到期、需要出复习题的知识点对应的复习题（依据 chemistry-3star-draft.md 第五节 A、B、C）。
///
/// - 间隔未配置（null）时返回空列表，3★ 不启用。
/// - 只返回 2★ 已达到、未通过复习、且题库中有 2★ 未用过的题目的知识点。
/// - 复习题不得是 2★ 作答过的题目（总监决定 B）。
List<Question> dueReviewQuestions({
  required ChemistryScoring scoring,
  required List<Question> pool,
  required DateTime now,
}) {
  final interval = scoring.reviewInterval;
  if (interval == null) return const [];

  final out = <Question>[];
  final knowledgePointIds = pool.map((q) => q.knowledgePointId).toSet();
  for (final kp in knowledgePointIds) {
    final twoStarAt = scoring.twoStarAchievedAt(kp);
    if (twoStarAt == null) continue;
    if (scoring.isReviewPassed(kp) || scoring.isMastered(kp, 3)) continue;
    if (!isReviewDue(twoStarAt: twoStarAt, interval: interval, now: now)) {
      continue;
    }
    final question = pickReviewQuestionExcluding(
      pool: pool,
      knowledgePointId: kp,
      excluded: scoring.twoStarQuestionIds(kp),
    );
    if (question != null) out.add(question);
  }
  return out;
}
