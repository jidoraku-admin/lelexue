import 'question.dart';
import 'chemistry_unit1_content.dart';

/// 第一单元 3★ 迁移题（设计稿第 2 节「3★ 迁移」与第 4.0 节）。
///
/// 与 1★、2★ 使用同一知识点，但题目情境全部换成新语境（家庭、厨房、天气、实验室装置等），
/// 只用于统计「新语境正确率」。原创题干，不复制教材文字。
/// 3★ 还需间隔复习通过一次（ChemistryScoring.recordReview）；间隔配置未下发前 3★ 不启用。
/// 草稿：题目上线前需真人审核（#23 审核第 5 条）。

final List<Question> u1aLevel3Questions = [
  Question(
    id: 'u1a-l3-q1',
    knowledgePointId: 'chemistry.g9.v1.u01.k001',
    level: 3,
    prompt: '家中水壶内壁结了一层水垢（主要成分是碳酸钙），用食醋浸泡后会产生气泡。这一变化属于？',
    options: ['物理变化', '化学变化', '既不是物理变化也不是化学变化'],
    answerIndex: 1,
    explanation: '醋酸与碳酸钙反应生成了新物质（如二氧化碳），是化学变化。',
  ),
  Question(
    id: 'u1a-l3-q2',
    knowledgePointId: 'chemistry.g9.v1.u01.k001',
    level: 3,
    prompt: '冬天，玻璃窗内侧出现一层水珠，是室内的水蒸气遇冷变成了液态水。这一变化属于？',
    options: ['化学变化', '物理变化', '既是物理变化也是化学变化'],
    answerIndex: 1,
    explanation: '水蒸气变为液态水只是状态改变，水分子本身没有变化，是物理变化。',
  ),
  Question(
    id: 'u1a-l3-q3',
    knowledgePointId: 'chemistry.g9.v1.u01.k001',
    level: 3,
    prompt: '把一小段铜丝放在酒精灯火焰上灼烧，表面变成黑色。这一变化属于？',
    options: ['物理变化', '化学变化', '状态变化'],
    answerIndex: 1,
    explanation: '铜与氧气反应生成了黑色的氧化铜，有新物质生成，是化学变化。',
  ),
  Question(
    id: 'u1a-l3-q4',
    knowledgePointId: 'chemistry.g9.v1.u01.k001',
    level: 3,
    prompt: '下列哪一项现象最能说明发生了化学变化？',
    options: ['溶液颜色变浅', '生成了气体或沉淀等新物质', '物体的体积变小'],
    answerIndex: 1,
    explanation: '颜色、体积的变化可能只是物理变化；有新物质生成才是化学变化的根本特征。',
  ),
  Question(
    id: 'u1a-l3-q5',
    knowledgePointId: 'chemistry.g9.v1.u01.k001',
    level: 3,
    prompt: '果汁放入冰箱冷冻室制成冰块，果汁中的糖分子没有改变。这一变化属于？',
    options: ['化学变化', '物理变化', '分解反应'],
    answerIndex: 1,
    explanation: '果汁结冰只是状态改变，糖分子没有变成别的物质，是物理变化。',
  ),
  Question(
    id: 'u1a-l3-q6',
    knowledgePointId: 'chemistry.g9.v1.u01.k001',
    level: 3,
    prompt: '用稀盐酸除去铁制品表面的铁锈（氧化铁），溶液逐渐变黄。这一变化属于？',
    options: ['物理变化', '化学变化', '既不是物理变化也不是化学变化'],
    answerIndex: 1,
    explanation: '盐酸与氧化铁反应生成了新物质氯化铁，是化学变化。',
  ),
];

final List<Question> u1bLevel3Questions = [
  Question(
    id: 'u1b-l3-q1',
    knowledgePointId: 'chemistry.g9.v1.u01.k002',
    level: 3,
    prompt: '实验室用试管夹夹持试管加热，试管夹应夹在试管的哪个位置？',
    options: ['靠近管口', '距管口约三分之一处', '靠近管底'],
    answerIndex: 1,
    explanation: '试管夹应夹在距管口约三分之一处，便于手持并使试管受热稳定。\n$u1bSafetyTip',
  ),
  Question(
    id: 'u1b-l3-q2',
    knowledgePointId: 'chemistry.g9.v1.u01.k002',
    level: 3,
    prompt: '用胶头滴管向试管中滴加少量液体，正确的操作是？',
    options: ['伸入试管内部并接触试管壁', '垂直悬空在试管口上方滴加', '平放在桌面上滴加'],
    answerIndex: 1,
    explanation: '滴加时胶头滴管应垂直悬空在容器口上方，防止接触容器壁造成污染。\n$u1bSafetyTip',
  ),
  Question(
    id: 'u1b-l3-q3',
    knowledgePointId: 'chemistry.g9.v1.u01.k002',
    level: 3,
    prompt: '在实验室量取 50mL 水，最适合选用哪种量筒？',
    options: ['10mL 量筒', '50mL 量筒', '100mL 烧杯'],
    answerIndex: 1,
    explanation: '量筒量程应接近所量取的体积，误差较小；烧杯不能用来准确量取体积。\n$u1bSafetyTip',
  ),
  Question(
    id: 'u1b-l3-q4',
    knowledgePointId: 'chemistry.g9.v1.u01.k002',
    level: 3,
    prompt: '实验中取用剩余的药品，应该怎样处理？',
    options: ['放回原试剂瓶', '放入指定的废弃物容器中', '倒回另一个试剂瓶'],
    answerIndex: 1,
    explanation: '剩余药品既不能放回原瓶，也不能随意丢弃，应放入指定的废弃物容器中。\n$u1bSafetyTip',
  ),
  Question(
    id: 'u1b-l3-q5',
    knowledgePointId: 'chemistry.g9.v1.u01.k002',
    level: 3,
    prompt: '用试管加热液体时，试管口应朝向哪个方向？',
    options: ['朝向自己', '朝向无人的一侧', '朝向同组同学'],
    answerIndex: 1,
    explanation: '加热时液体可能喷出，试管口不能对着人，应朝向无人的一侧。\n$u1bSafetyTip',
  ),
  Question(
    id: 'u1b-l3-q6',
    knowledgePointId: 'chemistry.g9.v1.u01.k002',
    level: 3,
    prompt: '洗涤后的仪器，判断是否已洗干净的标准是？',
    options: ['内壁附着的水既不聚成水滴，也不成股流下', '内壁能看到水，就说明洗干净了', '外壁干净即可'],
    answerIndex: 0,
    explanation: '仪器洗净的标志是内壁附着的水既不聚成水滴，也不成股流下。\n$u1bSafetyTip',
  ),
];
