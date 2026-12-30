import 'dart:math';

import 'basket_model.dart';
import 'fragment_words_model.dart';
import 'pour_sort_model.dart';
import 'triple_match_model.dart';

// 答错回到学习后重玩同一关（没有备用关时）：把题目和选项的顺序打乱，内容和答案不变（C-IN-284）。

/// 倒水分类：普通与「读数不变」两种打乱物品和瓶子顺序；配平、收集气体按步骤走，保持原样。
PourLevel shuffledPour(PourLevel p, Random r) {
  if (p.mode != '' && p.mode != 'invariant') return p;
  return PourLevel(
    id: p.id,
    knowledgePointId: p.knowledgePointId,
    level: p.level,
    title: p.title,
    explain: p.explain,
    bottles: [...p.bottles]..shuffle(r),
    items: [...p.items]..shuffle(r),
    mode: p.mode,
    checks: p.checks,
    reactions: p.reactions,
    elements: p.elements,
    twinOnly: p.twinOnly,
  );
}

/// 碎片拼词：打乱目标顺序（碎片池按目标顺序生成，所以碎片位置也跟着变）。
FragmentLevel shuffledFragments(FragmentLevel f, Random r) => FragmentLevel(
  id: f.id,
  knowledgePointId: f.knowledgePointId,
  level: f.level,
  title: f.title,
  targets: [...f.targets]..shuffle(r),
  extraFragments: f.extraFragments,
  explain: f.explain,
  twinOnly: f.twinOnly,
);

/// 三合一：打乱组的顺序（卡片按组生成，所以卡片位置也跟着变）。
TripleLevel shuffledTriple(TripleLevel t, Random r) => TripleLevel(
  id: t.id,
  knowledgePointId: t.knowledgePointId,
  level: t.level,
  title: t.title,
  groups: [...t.groups]..shuffle(r),
  explain: t.explain,
  twinOnly: t.twinOnly,
);

/// 分类篮：打乱物品和篮子的顺序；每组数量（groupSize）不变，取前 groupSize 个。
BasketQuestion shuffledBasket(BasketQuestion b, Random r) => BasketQuestion(
  id: b.id,
  knowledgePointId: b.knowledgePointId,
  level: b.level,
  title: b.title,
  baskets: [...b.baskets]..shuffle(r),
  items: [...b.items]..shuffle(r),
  groupSize: b.groupSize,
  safety: b.safety,
  explain: b.explain,
  retryHint: b.retryHint,
);
