// 第六章 质量与密度 · 概念关题目（原创，共 7 题）。
//
// 教材依据：人教版八年级上册第六章第 1 节（质量、天平、质量单位换算）与第 2 节（密度、ρ = m/V）。
// 情境与选项为原创，不入库教材原文。设计依据：docs/product/physics.md 第 6.4 节。
// 玩法：本关先用选择题（设计稿写作「数值、选择」，数值题沿用 F2 模型，后续接入）。

class MassDensityQuestion {
  const MassDensityQuestion(
    this.prompt, {
    required this.options,
    required this.correctIndex,
    required this.section,
  });

  final String prompt;
  final List<String> options;
  final int correctIndex;

  /// 所属小节：1 = 质量（1★），2 = 密度（2★）。
  final int section;

  bool judge(int chosenIndex) => chosenIndex == correctIndex;
}

const List<MassDensityQuestion> ch06MassDensityQuestions = [
  MassDensityQuestion(
    '灯灯：一袋大米的质量是 5 kg，换算成 g 是多少？',
    options: ['5 g', '500 g', '5000 g', '50000 g'],
    correctIndex: 2,
    section: 1,
  ),
  MassDensityQuestion(
    '灯灯：1 t 等于多少 kg？',
    options: ['1 kg', '100 kg', '1000 kg', '10000 kg'],
    correctIndex: 2,
    section: 1,
  ),
  MassDensityQuestion(
    '灯灯：用托盘天平称物体质量时，正确的放法是哪一种？',
    options: [
      '左盘放砝码，右盘放物体',
      '左盘放物体，右盘放砝码',
      '两个盘都放物体',
      '两个盘都放砝码',
    ],
    correctIndex: 1,
    section: 1,
  ),
  MassDensityQuestion(
    '灯灯：一块橡皮从教室搬到操场，它的质量会怎样变化？',
    options: ['变大', '变小', '不变', '无法判断'],
    correctIndex: 2,
    section: 1,
  ),
  MassDensityQuestion(
    '灯灯：某物体的质量是 20 g，体积是 10 cm³，它的密度是多少？',
    options: ['0.5 g/cm³', '2 g/cm³', '10 g/cm³', '200 g/cm³'],
    correctIndex: 1,
    section: 2,
  ),
  MassDensityQuestion(
    '灯灯：甲、乙是同一种材料制成的物体，甲的体积是乙的 2 倍。甲的质量与乙的质量关系是？',
    options: ['甲是乙的一半', '甲与乙相等', '甲是乙的 2 倍', '无法比较'],
    correctIndex: 2,
    section: 2,
  ),
  MassDensityQuestion(
    '灯灯：1 g/cm³ 换算成 kg/m³ 是多少？',
    options: ['1 kg/m³', '100 kg/m³', '1000 kg/m³', '10000 kg/m³'],
    correctIndex: 2,
    section: 2,
  ),
];
