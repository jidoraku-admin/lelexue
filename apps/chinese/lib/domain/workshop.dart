// CH-66-e：汉字工坊（第一单元样板）的三档与收尾「道理」。
// 设计见 docs/product/chinese-learn-first-design.md 第 4 节：三档自选、不排名、不影响星级。

import 'package:shared/game_kit/game_kit.dart';

import 'radical_pick_session.dart';

/// 三档：基础（正确项有提示框）、标准（无框）、提高（从本课全部候选字里自己找）。
enum WorkshopTier { basic, standard, advanced }

String workshopTierLabel(WorkshopTier t) => switch (t) {
  WorkshopTier.basic => '基础（有提示框）',
  WorkshopTier.standard => '标准',
  WorkshopTier.advanced => '提高（自己找）',
};

/// 按档位整理题目：提高档每题的候选字换成本课全部候选字（按 id 去重，保序）。
List<RadicalQuestion> workshopQuestionsFor(
  WorkshopTier tier,
  List<RadicalQuestion> base,
) {
  if (tier != WorkshopTier.advanced) return base;
  final library = <String, GameItem>{};
  for (final q in base) {
    for (final o in q.options) {
      library.putIfAbsent(o.id, () => o);
    }
  }
  return [
    for (final q in base)
      RadicalQuestion(
        radical: q.radical,
        options: library.values.toList(),
        answer: q.answer,
      ),
  ];
}

/// 收尾「你刚才用到的道理」：由本关用到的偏旁生成一句。
String workshopPrinciple(Iterable<String> radicals) {
  final rs = radicals.toSet().toList();
  if (rs.isEmpty) return '看偏旁，就能猜出字和什么有关。';
  final names = rs.map((r) => '「$r」').join();
  return '看偏旁，就能猜出字和什么有关：这一关你用到了$names。';
}

/// 错题回收小关：只留本关答错过的题（按答案 id），保持原顺序；没有错题返回空表。
List<RadicalQuestion> workshopRecycleQuestions(
  List<RadicalQuestion> questions,
  Set<String> wrongAnswerIds,
) => [
  for (final q in questions)
    if (wrongAnswerIds.contains(q.answer.id)) q,
];
