/// 英语各单元知识点（与 docs/data/english-g3a-knowledge-points.json 一致）。
/// Unit 1 见 #95；Unit 2、Unit 3 见 #190（清单为草稿，validation 为 not_checked，核对完成前不得发布）。
library;

class KnowledgePoint {
  const KnowledgePoint({
    required this.id,
    required this.name,
    required this.pattern,
  });

  final String id;
  final String name;
  final String pattern;
}

const unit1KnowledgePoints = <KnowledgePoint>[
  KnowledgePoint(
    id: 'english.g3.v1.u01.k001',
    name: '问候时段',
    pattern: 'Good morning / afternoon / evening / night.',
  ),
  KnowledgePoint(
    id: 'english.g3.v1.u01.k002',
    name: '告别',
    pattern: 'Goodbye. / Bye.',
  ),
  KnowledgePoint(
    id: 'english.g3.v1.u01.k003',
    name: '打招呼',
    pattern: 'Hello. / Hi.',
  ),
  KnowledgePoint(
    id: 'english.g3.v1.u01.k004',
    name: '询问名字',
    pattern: "What's your name?",
  ),
  KnowledgePoint(
    id: 'english.g3.v1.u01.k005',
    name: '自我介绍',
    pattern: "I'm ___.",
  ),
  KnowledgePoint(
    id: 'english.g3.v1.u01.k006',
    name: '互相介绍',
    pattern: "Hi, ___. I'm ___.",
  ),
];

const unit2KnowledgePoints = <KnowledgePoint>[
  KnowledgePoint(
    id: 'english.g3.v1.u02.k001',
    name: '说自己有物品',
    pattern: 'I have a ___. / Me too.',
  ),
  KnowledgePoint(
    id: 'english.g3.v1.u02.k002',
    name: '说找不到物品',
    pattern: "I can't find my ___.",
  ),
  KnowledgePoint(
    id: 'english.g3.v1.u02.k003',
    name: '请求借用',
    pattern: 'Can I use your ___?',
  ),
  KnowledgePoint(
    id: 'english.g3.v1.u02.k004',
    name: '同意与递送',
    pattern: 'Sure, here you are. / Here you are.',
  ),
  KnowledgePoint(
    id: 'english.g3.v1.u02.k005',
    name: '抱歉说没有',
    pattern: "Sorry, I don't have a ___.",
  ),
  KnowledgePoint(
    id: 'english.g3.v1.u02.k006',
    name: '道谢与回应',
    pattern: "Thank you! / You're welcome!",
  ),
  KnowledgePoint(
    id: 'english.g3.v1.u02.k007',
    name: '夸赞物品',
    pattern: "It's nice!",
  ),
];

const unit3KnowledgePoints = <KnowledgePoint>[
  KnowledgePoint(
    id: 'english.g3.v1.u03.k001',
    name: '问东西是什么',
    pattern: "What's this? / It's a ___.",
  ),
  KnowledgePoint(
    id: 'english.g3.v1.u03.k002',
    name: '说东西是什么',
    pattern: "It's a ___.",
  ),
  KnowledgePoint(
    id: 'english.g3.v1.u03.k003',
    name: '请求一起玩',
    pattern: 'Can I play with your toy ___?',
  ),
  KnowledgePoint(
    id: 'english.g3.v1.u03.k004',
    name: '同意',
    pattern: 'Sure, here you are.',
  ),
  KnowledgePoint(
    id: 'english.g3.v1.u03.k005',
    name: '展示与夸赞',
    pattern: "Look! I have a ___! / It's so nice!",
  ),
  KnowledgePoint(
    id: 'english.g3.v1.u03.k006',
    name: '送礼与分享',
    pattern: "This is a gift for you. / Let's share ___.",
  ),
  KnowledgePoint(
    id: 'english.g3.v1.u03.k007',
    name: '生日祝福',
    pattern: 'Happy birthday!',
  ),
];

/// 按单元代码（如 "Unit 2"）取知识点清单；没有清单的单元返回空列表，地图上不显示单元验收入口。
List<KnowledgePoint> knowledgePointsFor(String unitCode) {
  switch (unitCode) {
    case 'Unit 1':
      return unit1KnowledgePoints;
    case 'Unit 2':
      return unit2KnowledgePoints;
    case 'Unit 3':
      return unit3KnowledgePoints;
    default:
      return const <KnowledgePoint>[];
  }
}
