import 'chemistry_unit1_drop_content.dart';
import 'question.dart';

/// 第一单元「下落选择」2★ 应用题（学科内玩法，对应 k001 物理变化与化学变化）。
///
/// 设计依据：docs/product/chemistry.md 第 4.0 节「2★、3★ 留待后续切片」与第 2 节掌握门槛（2★ 应用：正确率 ≥80% 且不少于 5 题）。
/// 与 1★ 识别题使用同一知识点，情境换成生活与实验中的应用。原创题干，不复制教材文字。
/// 选项与 1★ 下落选择一致（[u1DropOptions]），玩法仍留在化学学科内。
/// 草稿：题目上线前需真人审核（#23 审核第 5 条）。
final List<Question> u1DropLevel2Questions = [
  Question(
    id: 'u1drop-l2-q1',
    knowledgePointId: 'chemistry.g9.v1.u01.k001',
    level: 2,
    prompt: '蜡烛燃烧时，把干冷的烧杯罩在火焰上方，烧杯内壁出现水雾。这一变化属于？',
    options: u1DropOptions,
    answerIndex: u1DropChemicalIndex,
    explanation: '蜡烛燃烧生成了新物质水，水蒸气遇冷凝结成水雾，因此属于化学变化。',
  ),
  Question(
    id: 'u1drop-l2-q2',
    knowledgePointId: 'chemistry.g9.v1.u01.k001',
    level: 2,
    prompt: '往水里加入食盐，搅拌后食盐消失，水变咸了。这一变化属于？',
    options: u1DropOptions,
    answerIndex: u1DropPhysicalIndex,
    explanation: '食盐只是分散在水中，形成溶液，没有新物质生成，属于物理变化。',
  ),
  Question(
    id: 'u1drop-l2-q3',
    knowledgePointId: 'chemistry.g9.v1.u01.k001',
    level: 2,
    prompt: '牛奶放在常温下几天后变酸，并产生了新的气味。这一变化属于？',
    options: u1DropOptions,
    answerIndex: u1DropChemicalIndex,
    explanation: '微生物作用使牛奶中的成分发生变化，生成了新物质，属于化学变化。',
  ),
  Question(
    id: 'u1drop-l2-q4',
    knowledgePointId: 'chemistry.g9.v1.u01.k001',
    level: 2,
    prompt: '工业上利用液态空气中各成分沸点不同，逐步升温分离出氧气。这一变化属于？',
    options: u1DropOptions,
    answerIndex: u1DropPhysicalIndex,
    explanation: '分离过程只是各成分的状态与位置改变，没有新物质生成，属于物理变化。',
  ),
  Question(
    id: 'u1drop-l2-q5',
    knowledgePointId: 'chemistry.g9.v1.u01.k001',
    level: 2,
    prompt: '面团放置一段时间后，体积变大，并产生了酸味。这一变化属于？',
    options: u1DropOptions,
    answerIndex: u1DropChemicalIndex,
    explanation: '发酵过程中产生了新物质，所以是化学变化；体积变大是结果之一，不是判断依据。',
  ),
  Question(
    id: 'u1drop-l2-q6',
    knowledgePointId: 'chemistry.g9.v1.u01.k001',
    level: 2,
    prompt: '用拉丝机把一根铜丝拉长变细，铜的成分没有变化。这一变化属于？',
    options: u1DropOptions,
    answerIndex: u1DropPhysicalIndex,
    explanation: '只是形状改变，铜仍是铜，没有新物质生成，属于物理变化。',
  ),
];
