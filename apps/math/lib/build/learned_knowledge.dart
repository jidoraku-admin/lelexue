// MA-185 ⑤：结算页「这一局学到了什么」改成本课知识点讲解，不再复述题干或写「第 N 关」。
// 只用本册课本知识点；同一知识点只列一条。
import 'package:shared/widgets/settlement_panel.dart';

typedef KnowledgeRule = ({String title, String explanation});

/// 按题干分类到知识点；同一标题只出现一次，按首次出现的顺序。
List<SettlementLearnedItem> knowledgeItems(
  Iterable<String> prompts,
  KnowledgeRule Function(String prompt) classify,
) {
  final seen = <String>{};
  final out = <SettlementLearnedItem>[];
  for (final p in prompts) {
    final r = classify(p);
    if (!seen.add(r.title)) continue;
    out.add(SettlementLearnedItem(title: r.title, explanation: r.explanation));
  }
  return out;
}

KnowledgeRule netKnowledge(String prompt) => prompt.contains('折不成')
    ? (
        title: '判断展开图能不能折成盒',
        explanation:
            '折的时候如果有两个面叠到同一个位置，就折不成盒；'
            '每个面都有各自的位置，才能折成盒。',
      )
    : (
        title: '展开图折成盒',
        explanation:
            '先看每个面和哪几个面挨着，对着的两个面形状一样；'
            '把面片放到对应的位置，就能折成盒。',
      );

KnowledgeRule findAngleKnowledge(String prompt) {
  if (prompt.contains('锐角') || prompt.contains('比直角小')) {
    return (title: '比直角小的角', explanation: '比直角小的角叫锐角，开口比直角窄。');
  }
  if (prompt.contains('比直角大')) {
    return (title: '比直角大的角', explanation: '比直角大的角，开口比直角宽；用三角尺的直角比一比就能分出来。');
  }
  return (title: '认识直角', explanation: '直角像书本的角，方方正正；用三角尺的直角比一比，正好重合的才是直角。');
}

KnowledgeRule fractionOpsKnowledge(String prompt) {
  if (prompt.contains('对不对')) {
    return (
      title: '验算同分母分数的加减',
      explanation: '同分母分数相加减，分母不变，只把份数相加或相减。如 2/5 加 1/5 是 3/5，不是 3/10。',
    );
  }
  if (prompt.contains('刚好把整条涂满')) {
    return (
      title: '几分之几加几分之几等于 1',
      explanation: '一整条平均分成几份，涂满就是几份都涂上，也就是 1。如 3/8 再加 5/8 就是 8/8，等于 1。',
    );
  }
  if (prompt.contains('从短到长')) {
    return (
      title: '同分母分数比大小',
      explanation: '分母相同时，涂的份数越多，分数越大。如 5/6 比 3/6 大，3/6 比 2/6 大。',
    );
  }
  if (prompt.contains('拿走')) {
    return (
      title: '同分母分数相减',
      explanation: '分母相同，把份数相减就行，分母不变。如 5/8 去掉 2/8，还剩 3/8。',
    );
  }
  return (
    title: '同分母分数相加',
    explanation: '分母相同，把份数相加就行，分母不变。如 3/8 加 2/8 是 5/8。',
  );
}

KnowledgeRule tileKnowledge(String prompt) => prompt.contains('/')
    ? (
        title: '用格子拼分数',
        explanation:
            '把一个整体平均分成几份，涂色的几份就是几分之几；'
            '分母相同的两块接起来，只要把份数加起来。',
      )
    : (
        title: '把大长方形拆成小块',
        explanation:
            '一个大长方形可以拆成几块小的，分别数出每块有几个，再合起来；'
            '比如 4×8 可以拆成 4×5 和 4×3。',
      );

KnowledgeRule lineClearKnowledge(String prompt) {
  if (prompt.contains('/')) {
    return (
      title: '分数凑满 1',
      explanation: '分母相同的分数，份数合起来正好是分母，就凑满 1，比如 3/8 和 5/8。',
    );
  }
  if (prompt.contains('进')) {
    return (title: '凑十与进位', explanation: '一位上凑满 10 个，就向前一位进 1。');
  }
  return (
    title: '凑十',
    explanation: '先找两个数合起来是 10，比如 6 和 4、3 和 7；有的行要三块才能凑成 10。',
  );
}
