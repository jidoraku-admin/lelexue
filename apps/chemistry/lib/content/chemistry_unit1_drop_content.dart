import 'question.dart';

/// 第一单元「下落选择」题目（学科内玩法，1★ 识别，对应 k001 物理变化与化学变化）。
///
/// 设计依据：docs/product/chemistry.md 第 2 节「下落选择：化学变化与物理变化判断（首批，化学需要）」。
/// 玩法留在化学学科内，不进入共通框架（见 #6 的 v0.17 更正记录）。
/// 原创题干，不复制教材文字。草稿：题目上线前需真人审核（#23 审核第 5 条）。
///
/// 选项固定两个：[u1DropChemicalIndex] 为化学变化，[u1DropPhysicalIndex] 为物理变化。
const List<String> u1DropOptions = ['化学变化', '物理变化'];
const int u1DropChemicalIndex = 0;
const int u1DropPhysicalIndex = 1;

final List<Question> u1DropQuestions = [
  Question(
    id: 'u1drop-q1',
    knowledgePointId: 'chemistry.g9.v1.u01.k001',
    level: 1,
    prompt: '铁锅在潮湿的空气中逐渐生锈',
    options: u1DropOptions,
    answerIndex: u1DropChemicalIndex,
    explanation: '铁与空气中的氧气、水发生反应，生成了新物质铁锈，属于化学变化。',
  ),
  Question(
    id: 'u1drop-q2',
    knowledgePointId: 'chemistry.g9.v1.u01.k001',
    level: 1,
    prompt: '冰块在室温下融化成水',
    options: u1DropOptions,
    answerIndex: u1DropPhysicalIndex,
    explanation: '冰和水是同一种物质的不同状态，只是状态改变，没有新物质生成，属于物理变化。',
  ),
  Question(
    id: 'u1drop-q3',
    knowledgePointId: 'chemistry.g9.v1.u01.k001',
    level: 1,
    prompt: '通电后，水分解生成氢气和氧气',
    options: u1DropOptions,
    answerIndex: u1DropChemicalIndex,
    explanation: '水分解生成了氢气和氧气两种新物质，属于化学变化。',
  ),
  Question(
    id: 'u1drop-q4',
    knowledgePointId: 'chemistry.g9.v1.u01.k001',
    level: 1,
    prompt: '酒精在敞口容器中逐渐挥发',
    options: u1DropOptions,
    answerIndex: u1DropPhysicalIndex,
    explanation: '酒精由液态变为气态，分子本身没有改变，也没有新物质生成，属于物理变化。',
  ),
  Question(
    id: 'u1drop-q5',
    knowledgePointId: 'chemistry.g9.v1.u01.k001',
    level: 1,
    prompt: '澄清石灰水久置后，表面出现一层白膜',
    options: u1DropOptions,
    answerIndex: u1DropChemicalIndex,
    explanation: '石灰水中的氢氧化钙与空气中的二氧化碳反应，生成了新物质碳酸钙，属于化学变化。',
  ),
  Question(
    id: 'u1drop-q6',
    knowledgePointId: 'chemistry.g9.v1.u01.k001',
    level: 1,
    prompt: '干冰放在空气中逐渐变小，直接变成气体',
    options: u1DropOptions,
    answerIndex: u1DropPhysicalIndex,
    explanation: '干冰（固态二氧化碳）升华为二氧化碳气体，只是状态改变，属于物理变化。',
  ),
];
