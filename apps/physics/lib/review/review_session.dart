// 第一章复习题选取（PH-113-b，物理-121）。
//
// 依据：docs/product/physics.md §2.1 第 5 条；题量定为每次 3 个知识点 × 每点 2 题。
// 只做选题，不做调度：哪些知识点到期由 [PhysicsReviewBook.planToday] 决定（PH-113-a）。
import '../core/physics_assets.dart';
import 'package:shared/spaced_review/spaced_review.dart';

import '../data/question_bank.dart';

/// 第一章复习题库文件。
String get ch01ReviewAsset => physicsData('ch01-review.json');

/// 一张复习卡：一个知识点及其题目。
class ReviewCard {
  const ReviewCard({
    required this.knowledgePointId,
    required this.title,
    required this.items,
    this.pairExtra,
  });

  final String knowledgePointId;
  final String title;
  final List<BankItem> items;
  final List<BankItem>? pairExtra;

  /// 配对巩固用的题：同一知识点里刚才没答过的题；题库不够时才退回刚答过的题。
  List<BankItem> get pairItems => pairExtra ?? items;
}

/// 一次复习：若干张复习卡。
class ReviewSession {
  const ReviewSession(this.cards);

  final List<ReviewCard> cards;

  bool get isEmpty => cards.isEmpty;
}

/// 第二章复习题库文件（PH-205，物理-31）。
String get ch02ReviewAsset => physicsData('ch02-review.json');

/// 第三章复习题库文件（PH-306，物理-65）。
String get ch03ReviewAsset => physicsData('ch03-review.json');

/// 第四章复习题库文件（PH-406，物理-68）。
String get ch04ReviewAsset => physicsData('ch04-review.json');

/// 第五章复习题库文件（PH-504，物理-41）。
String get ch05ReviewAsset => physicsData('ch05-review.json');

/// 第六章复习题库文件（PH-605）。
String get ch06ReviewAsset => physicsData('ch06-review.json');

/// 复习题选取，按章注入知识点名称（名称来自知识点表数据，PH-IN-23）。
class ReviewSelector {
  const ReviewSelector(
    this.bank, {
    this.pointsPerSession = 3,
    this.questionsPerPoint = 2,
    required this.names,
  });

  final QuestionBank bank;
  final int pointsPerSession;
  final int questionsPerPoint;
  final Map<String, String> names;

  /// 按共通约定的复习题接口返回题号：做错过的题优先，其余按题库顺序。
  ReviewQuestionProvider get provider => ({
        required String knowledgePointId,
        required Set<String> wrongQuestionIds,
        required int count,
      }) =>
          [for (final it in _pick(knowledgePointId, wrongQuestionIds, count)) it.id];

  /// 由今日任务生成复习：取任务中前 [pointsPerSession] 个有题的知识点，
  /// 任务里排在前面的（强化队列、到期早的）优先。
  ReviewSession build(
    DailyReviewPlan plan, {
    Set<String> wrongQuestionIds = const {},
  }) {
    final cards = <ReviewCard>[];
    for (final kp in plan.knowledgePointIds) {
      if (cards.length >= pointsPerSession) break;
      final items = _pick(kp, wrongQuestionIds, questionsPerPoint);
      if (items.isEmpty) continue;
      cards.add(ReviewCard(
        knowledgePointId: kp,
        title: names[kp] ?? kp,
        items: items,
        pairExtra: _pairExtra(kp, items),
      ));
    }
    return ReviewSession(cards);
  }

  /// 配对用的另一批题：同知识点、选择题、不在刚答的题里；少于 2 道则返回 null（退回原题）。
  List<BankItem>? _pairExtra(String kp, List<BankItem> asked) {
    final ids = {for (final it in asked) it.id};
    final extra = [
      for (final it in bank.items)
        if (it.knowledgePoint == kp &&
            it.answerKind == 'choice' &&
            !ids.contains(it.id))
          it,
    ];
    if (extra.length < 2) return null;
    return extra.take(questionsPerPoint).toList();
  }

  List<BankItem> _pick(String kp, Set<String> wrong, int count) {
    final own = [
      for (final it in bank.items)
        if (it.knowledgePoint == kp && it.answerKind == 'choice') it,
    ];
    final wrongFirst = [
      ...own.where((it) => wrong.contains(it.id)),
      ...own.where((it) => !wrong.contains(it.id)),
    ];
    return wrongFirst.take(count).toList();
  }
}
