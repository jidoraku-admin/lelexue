/// 「实验配方」玩法数据（C-IN-15，设计 docs/product/chemistry-learn-first-design.md 第 4 节）。
/// 第一单元样板两课；知识点依据课本内容提要自写，不含课本原文（0003/0012），待审核泳道核对。
/// 文案不含剂量与在家操作；错误只给温和文字，不出吓人画面（0043）。
enum RecipeTier { basic, standard, advanced }

extension RecipeTierLabel on RecipeTier {
  String get label => switch (this) {
    RecipeTier.basic => '基础（有步骤提示）',
    RecipeTier.standard => '标准（提示可按需看）',
    RecipeTier.advanced => '提高（无提示，多一个干扰项）',
  };
}

class RecipeStep {
  const RecipeStep({
    required this.id,
    required this.prompt,
    required this.correct,
    required this.wrongs,
    required this.distractor,
    required this.hint,
    required this.nudge,
    required this.why,
  });

  final String id;
  final String prompt;
  final String correct;

  /// 基础、标准档出现的两个错误选项。
  final List<String> wrongs;

  /// 提高档多出的干扰项。
  final String distractor;
  final String hint;

  /// 选错后的温和提示（不出现吓人描述）。
  final String nudge;

  /// 选对后的一句为什么。
  final String why;
}

class Recipe {
  const Recipe({
    required this.lessonShortId,
    required this.title,
    required this.intro,
    required this.steps,
    required this.takeaway,
  });

  final String lessonShortId;
  final String title;
  final String intro;
  final List<RecipeStep> steps;

  /// 游戏结束的「你刚才用到的道理」（B1）。
  final List<String> takeaway;
}

const recipes = <Recipe>[
  Recipe(
    lessonShortId: 'u01.l1',
    title: '实验配方：辨别变化',
    intro: '小化学家在桌上摆了蜡烛、冰块和铁钉，要把每一步观察判断做对。',
    steps: [
      RecipeStep(
        id: 'r1-s1',
        prompt: '冰块在桌上化成了水，下一步怎么判断？',
        correct: '看有没有新物质：还是水，只是状态变了',
        wrongs: ['看它变小了，就是化学变化', '看它变凉了，就是化学变化'],
        distractor: '看它颜色变没变，就能定结论',
        hint: '判断的关键是有没有生成别的物质。',
        nudge: '变小、变凉都不能说明生成了别的物质，再想想「物质还是不是它」。',
        why: '冰和水是同一种物质，没有新物质，是物理变化。',
      ),
      RecipeStep(
        id: 'r1-s2',
        prompt: '蜡烛点燃后越烧越短，还生成了水和二氧化碳，怎么判断？',
        correct: '生成了新物质，是化学变化',
        wrongs: ['只是形状变了，是物理变化', '蜡烛变少了，是物理变化'],
        distractor: '火焰是亮的，所以是物理变化',
        hint: '生成了水和二氧化碳，它们是不是蜡烛本来就有的？',
        nudge: '水和二氧化碳不是原来的蜡，再对照「有没有新物质」。',
        why: '燃烧生成了新物质，所以是化学变化。',
      ),
      RecipeStep(
        id: 'r1-s3',
        prompt: '「铁能导电」「铁会生锈」，哪个说的是化学性质？',
        correct: '铁会生锈：要经过化学变化才表现出来',
        wrongs: ['铁能导电：要经过化学变化才表现出来', '两个都不是性质'],
        distractor: '两个都是化学性质',
        hint: '化学性质要在化学变化中才显出来。',
        nudge: '导电时铁还是铁，不需要变成别的物质。',
        why: '生锈生成了新物质，所以「会生锈」是化学性质。',
      ),
    ],
    takeaway: [
      '判断变化先看有没有生成新物质：没有是物理变化，有是化学变化。',
      '性质分物理性质和化学性质，化学性质要在化学变化中才表现出来。',
    ],
  ),
  Recipe(
    lessonShortId: 'u01.l2',
    title: '实验配方：给试管里的液体加热',
    intro: '小化学家要在虚拟实验台上安全地加热少量液体，按正确的步骤一步步来。',
    steps: [
      RecipeStep(
        id: 'r2-s1',
        prompt: '动手前，第一步做什么？',
        correct: '检查试管有没有裂痕',
        wrongs: ['直接点燃酒精灯开始加热', '先把试管口对着同伴看一看'],
        distractor: '先找一个烧杯盖住试管',
        hint: '先确认仪器是完好的。',
        nudge: '有裂痕的试管受热容易破，先检查再动手，也别把试管口对着人。',
        why: '先检查仪器，才能放心加热。',
      ),
      RecipeStep(
        id: 'r2-s2',
        prompt: '怎么拿住试管来加热？',
        correct: '用试管夹夹在靠近试管口的位置',
        wrongs: ['用手直接握住试管底部', '把试管插在桌缝里'],
        distractor: '用镊子夹住试管中部',
        hint: '加热用的夹持工具叫试管夹。',
        nudge: '受热的试管会很烫，用手握不安全，换个夹持工具。',
        why: '试管夹夹在近口处，既稳又远离受热部位。',
      ),
      RecipeStep(
        id: 'r2-s3',
        prompt: '点火后，先怎么加热？',
        correct: '先让试管均匀受热（预热），再集中加热',
        wrongs: ['直接集中在一处加热', '加热到一半再换冷试管'],
        distractor: '先把试管放进冷水里再加热',
        hint: '受热不均容易出问题。',
        nudge: '一处受热过快，试管会受力不均，先让它整体慢慢热起来。',
        why: '预热使试管受热均匀，减少破裂的可能。',
      ),
      RecipeStep(
        id: 'r2-s4',
        prompt: '试管口应该朝哪里？',
        correct: '斜向上，并朝向没有人的方向',
        wrongs: ['朝向自己，方便看现象', '朝向旁边的同伴'],
        distractor: '竖直向下',
        hint: '想想万一液体溅出，不能对着人。',
        nudge: '试管口朝向有人的方向不安全，换个方向。',
        why: '口朝无人处，液体即使溅出也不会伤人。',
      ),
      RecipeStep(
        id: 'r2-s5',
        prompt: '加热结束后怎么收尾？',
        correct: '用灯帽盖灭酒精灯，让试管自然冷却',
        wrongs: ['用嘴吹灭酒精灯，立刻用冷水冲试管', '直接用手拿起试管检查'],
        distractor: '把酒精灯倒扣在桌上',
        hint: '灭灯用灯帽，热试管不要立刻遇冷。',
        nudge: '用嘴吹灯、热试管遇冷水都不安全，换成更稳妥的做法。',
        why: '灯帽盖灭最安全，自然冷却能保护试管。',
      ),
    ],
    takeaway: ['加热前先检查仪器；用试管夹夹持，口朝无人处。', '先预热再集中加热，结束用灯帽盖灭，试管自然冷却。'],
  ),
];

Recipe? recipeOfLesson(String lessonShortId) {
  for (final r in recipes) {
    if (r.lessonShortId == lessonShortId) return r;
  }
  return null;
}
