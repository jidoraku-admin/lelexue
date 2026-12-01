import 'question.dart';
import 'chemistry_unit1_content.dart';

/// 第一单元 2★ 应用题（设计稿第 4.0 节「2★、3★ 留待后续切片」）。
///
/// 与 1★ 识别题使用同一知识点，但情境换成生活与实验中的应用。原创题干，不复制教材文字。
/// 草稿：题目上线前需真人审核（#23 审核第 5 条）。
/// 2★ 门槛沿用 ChemistryScoring：≥80% 且不少于 5 题。

final List<Question> u1aLevel2Questions = [
  Question(
    id: 'u1a-l2-q1',
    knowledgePointId: 'chemistry.g9.v1.u01.k001',
    level: 2,
    prompt: '铁钉放在潮湿空气中一段时间后，表面出现红褐色的锈迹。这一变化属于？',
    options: ['物理变化', '化学变化', '既不是物理变化也不是化学变化'],
    answerIndex: 1,
    explanation: '铁锈是新生成的物质，所以是化学变化。',
  ),
  Question(
    id: 'u1a-l2-q2',
    knowledgePointId: 'chemistry.g9.v1.u01.k001',
    level: 2,
    prompt: '干冰放在桌面上会逐渐消失变成气体，没有新物质生成。这一变化属于？',
    options: ['化学变化', '物理变化', '分解反应'],
    answerIndex: 1,
    explanation: '干冰由固体直接变为二氧化碳气体，只是状态改变，属于物理变化。',
  ),
  Question(
    id: 'u1a-l2-q3',
    knowledgePointId: 'chemistry.g9.v1.u01.k001',
    level: 2,
    prompt: '蜡烛点燃后，石蜡先熔化，再燃烧。其中属于化学变化的是？',
    options: ['石蜡熔化成液体', '石蜡燃烧生成二氧化碳和水', '蜡烛被切成两段'],
    answerIndex: 1,
    explanation: '燃烧生成了新物质，是化学变化；熔化和切断只是形态改变。',
  ),
  Question(
    id: 'u1a-l2-q4',
    knowledgePointId: 'chemistry.g9.v1.u01.k001',
    level: 2,
    prompt: '小明看到水沸腾时冒出大量气泡，便判断这是化学变化。他的判断？',
    options: ['正确，有气泡产生就是化学变化', '不正确，水沸腾只是状态改变，没有新物质生成', '无法判断，需要测量温度'],
    answerIndex: 1,
    explanation: '气泡是水蒸气，水沸腾没有新物质生成，判断依据是有没有新物质，不是有没有气泡。',
  ),
  Question(
    id: 'u1a-l2-q5',
    knowledgePointId: 'chemistry.g9.v1.u01.k001',
    level: 2,
    prompt: '下列用途主要利用了化学性质的是？',
    options: ['用铜制作导线', '用天然气作燃料', '用干冰进行人工降雨'],
    answerIndex: 1,
    explanation: '燃烧需要通过化学变化才能表现出来，所以“可燃性”是化学性质；导电性和升华都是物理性质。',
  ),
  Question(
    id: 'u1a-l2-q6',
    knowledgePointId: 'chemistry.g9.v1.u01.k001',
    level: 2,
    prompt: '下列变化中，既有新物质生成，又伴有能量变化的是？',
    options: ['水结成冰', '镁条燃烧，发出耀眼白光并放热', '玻璃杯被打碎'],
    answerIndex: 1,
    explanation: '镁条燃烧生成了新物质氧化镁，并放出热量和光，是化学变化。',
  ),
];

final List<Question> u1bLevel2Questions = [
  Question(
    id: 'u1b-l2-q1',
    knowledgePointId: 'chemistry.g9.v1.u01.k002',
    level: 2,
    prompt: '要直接加热约 5mL 液体，最适合选用哪种仪器？',
    options: ['试管', '量筒', '集气瓶'],
    answerIndex: 0,
    explanation: '试管可以直接加热少量液体；量筒和集气瓶不能用来加热。\n$u1bSafetyTip',
  ),
  Question(
    id: 'u1b-l2-q2',
    knowledgePointId: 'chemistry.g9.v1.u01.k002',
    level: 2,
    prompt: '用酒精灯加热试管里的液体，正确的做法是？',
    options: ['用外焰加热，并使试管受热均匀', '用内焰加热，火焰越小越好', '让试管口对着自己加热'],
    answerIndex: 0,
    explanation: '酒精灯外焰温度最高；加热时试管口不能对着人，以免液体喷出伤人。\n$u1bSafetyTip',
  ),
  Question(
    id: 'u1b-l2-q3',
    knowledgePointId: 'chemistry.g9.v1.u01.k002',
    level: 2,
    prompt: '要量取 8mL 水，最适合使用哪种量筒？',
    options: ['10mL 量筒', '100mL 量筒', '烧杯'],
    answerIndex: 0,
    explanation: '量筒量程应接近所量取的体积，量程越接近误差越小；烧杯无法准确量取体积。\n$u1bSafetyTip',
  ),
  Question(
    id: 'u1b-l2-q4',
    knowledgePointId: 'chemistry.g9.v1.u01.k002',
    level: 2,
    prompt: '实验结束后，熄灭酒精灯的正确做法是？',
    options: ['用灯帽盖灭', '用嘴吹灭', '用水浇灭'],
    answerIndex: 0,
    explanation: '灯帽盖灭可以隔绝空气；用嘴吹容易引起火焰扩散，用水浇灭时酒精会浮在水面上扩散燃烧，都有危险。\n$u1bSafetyTip',
  ),
  Question(
    id: 'u1b-l2-q5',
    knowledgePointId: 'chemistry.g9.v1.u01.k002',
    level: 2,
    prompt: '下列操作中，正确的是？',
    options: ['把鼻子凑到容器口闻气体的气味', '用手直接拿取刚加热过的蒸发皿', '用药匙或纸槽取用粉末状药品'],
    answerIndex: 2,
    explanation: '闻气味时应用手轻轻扇动；刚加热过的仪器要用坩埚钳夹取；粉末状药品用药匙或纸槽取用。\n$u1bSafetyTip',
  ),
  Question(
    id: 'u1b-l2-q6',
    knowledgePointId: 'chemistry.g9.v1.u01.k002',
    level: 2,
    prompt: '过滤操作中，漏斗下端的管口应该？',
    options: ['紧靠烧杯内壁', '悬空放在烧杯口上方', '插入烧杯底部'],
    answerIndex: 0,
    explanation: '紧靠烧杯内壁可以防止液体溅出，也能使液体沿内壁流下。\n$u1bSafetyTip',
  ),
];
