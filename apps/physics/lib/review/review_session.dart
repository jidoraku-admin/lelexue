// 第一章复习题选取（PH-113-b，物理-121）。
//
// 依据：docs/product/physics.md §2.1 第 5 条；题量定为每次 3 个知识点 × 每点 2 题。
// 只做选题，不做调度：哪些知识点到期由 [PhysicsReviewBook.planToday] 决定（PH-113-a）。
import '../core/physics_assets.dart';
import 'package:shared/spaced_review/spaced_review.dart';

import '../data/question_bank.dart';

/// 第一章复习题库文件。
String get ch01ReviewAsset => physicsData('ch01-review.json');

/// 第一章知识点名称（复习卡标题用）。
const ch01KnowledgePointNames = <String, String>{
  'physics.g8.v1.u01.k001': '刻度尺读数',
  'physics.g8.v1.u01.k002': '平均速度',
  'physics.g8.v1.u01.k003': '匀速与变速',
  'physics.g8.v1.u01.k004': '参照物',
};

/// 一张复习卡：一个知识点及其题目。
class ReviewCard {
  const ReviewCard({
    required this.knowledgePointId,
    required this.title,
    required this.items,
  });

  final String knowledgePointId;
  final String title;
  final List<BankItem> items;
}

/// 一次复习：若干张复习卡。
class ReviewSession {
  const ReviewSession(this.cards);

  final List<ReviewCard> cards;

  bool get isEmpty => cards.isEmpty;
}

/// 第二章复习题库文件（PH-205，物理-31）。
String get ch02ReviewAsset => physicsData('ch02-review.json');

/// 第二章知识点名称（编号以 ch02-review.json 登记为准）。
const ch02KnowledgePointNames = <String, String>{
  'physics.g8.v1.u02.k001': '声音的产生',
  'physics.g8.v1.u02.k002': '声音的传播',
  'physics.g8.v1.u02.k003': '音调与频率',
  'physics.g8.v1.u02.k004': '超声与次声的应用',
  'physics.g8.v1.u02.k005': '回声定位',
  'physics.g8.v1.u02.k006': '分贝与噪声控制',
};

/// 第三章复习题库文件（PH-306，物理-65）。
String get ch03ReviewAsset => physicsData('ch03-review.json');

/// 第三章知识点名称（编号以 ch03-review.json 登记为准）。
const ch03KnowledgePointNames = <String, String>{
  'physics.g8.v1.u03.k001': '温度计原理与摄氏温度',
  'physics.g8.v1.u03.k002': '晶体与非晶体、熔点',
  'physics.g8.v1.u03.k003': '沸腾吸热且温度不变',
  'physics.g8.v1.u03.k004': '升华、凝华与三态循环',
};

/// 第四章复习题库文件（PH-406，物理-68）。
String get ch04ReviewAsset => physicsData('ch04-review.json');

/// 第四章知识点名称（编号以 ch04-review.json 登记为准）。
const ch04KnowledgePointNames = <String, String>{
  'physics.g8.v1.u04.k001': '光沿直线传播的条件',
  'physics.g8.v1.u04.k002': '反射定律',
  'physics.g8.v1.u04.k003': '平面镜成像特点',
  'physics.g8.v1.u04.k004': '折射时光线偏折方向',
  'physics.g8.v1.u04.k005': '白光色散与三原色',
};

/// 第五章复习题库文件（PH-504，物理-41）。
String get ch05ReviewAsset => physicsData('ch05-review.json');

/// 第五章知识点名称（编号以 ch05-review.json 登记为准）。
const ch05KnowledgePointNames = <String, String>{
  'physics.g8.v1.u05.k001': '凸透镜会聚',
  'physics.g8.v1.u05.k002': '凹透镜发散',
  'physics.g8.v1.u05.k003': '照相机、投影仪、放大镜',
  'physics.g8.v1.u05.k004': '物距与成像性质',
  'physics.g8.v1.u05.k005': '近视的矫正',
  'physics.g8.v1.u05.k006': '远视的矫正',
};

/// 第六章复习题库文件（PH-605）。
String get ch06ReviewAsset => physicsData('ch06-review.json');

/// 第六章知识点名称（编号以 ch06-review.json 登记为准）。
const ch06KnowledgePointNames = <String, String>{
  'physics.g8.v1.u06.k001': '天平的使用与读数',
  'physics.g8.v1.u06.k002': '质量单位换算',
  'physics.g8.v1.u06.k003': '密度定义与同种物质密度一定',
  'physics.g8.v1.u06.k004': '密度公式的变形应用',
  'physics.g8.v1.u06.k005': '量筒测不规则固体体积',
  'physics.g8.v1.u06.k006': '用密度间接求质量或体积',
};

/// 复习题选取，按章注入知识点名称（PH-205 泛化；第一章为默认）。
class ReviewSelector {
  const ReviewSelector(
    this.bank, {
    this.pointsPerSession = 3,
    this.questionsPerPoint = 2,
    this.names = ch01KnowledgePointNames,
  });

  /// 第二章：知识点名称换为第二章，其余参数不变。
  const ReviewSelector.ch02(this.bank)
      : pointsPerSession = 3,
        questionsPerPoint = 2,
        names = ch02KnowledgePointNames;

  /// 第三章：知识点名称换为第三章，其余参数不变。
  const ReviewSelector.ch03(this.bank)
      : pointsPerSession = 3,
        questionsPerPoint = 2,
        names = ch03KnowledgePointNames;

  /// 第四章：知识点名称换为第四章，其余参数不变。
  const ReviewSelector.ch04(this.bank)
      : pointsPerSession = 3,
        questionsPerPoint = 2,
        names = ch04KnowledgePointNames;

  /// 第五章：知识点名称换为第五章，其余参数不变。
  const ReviewSelector.ch05(this.bank)
      : pointsPerSession = 3,
        questionsPerPoint = 2,
        names = ch05KnowledgePointNames;

  /// 第六章：知识点名称换为第六章，其余参数不变。
  const ReviewSelector.ch06(this.bank)
      : pointsPerSession = 3,
        questionsPerPoint = 2,
        names = ch06KnowledgePointNames;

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
      ));
    }
    return ReviewSession(cards);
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

/// 第一章选题器（保留原名，行为不变）。
typedef Ch01ReviewSelector = ReviewSelector;
