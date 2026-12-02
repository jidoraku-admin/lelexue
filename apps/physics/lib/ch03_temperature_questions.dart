// 第三章 物态变化 · 概念关「温度」题目（原创，共 5 题）。
//
// 教材依据：人教版八年级上册第三章第 1 节 温度（液体温度计原理；摄氏温度的规定）。
// 情境与选项为原创，不入库教材原文。设计依据：docs/product/physics.md 第 6.4 节（第三章第 1 节，概念关，1★）。
// 玩法：本关用选择题（设计稿写作「点选、数值、配对」，概念关先做选择）。

class TemperatureConceptQuestion {
  const TemperatureConceptQuestion(
    this.prompt, {
    required this.options,
    required this.correctIndex,
  });

  final String prompt;
  final List<String> options;
  final int correctIndex;

  bool judge(int chosenIndex) => chosenIndex == correctIndex;
}

const List<TemperatureConceptQuestion> ch03TemperatureQuestions = [
  TemperatureConceptQuestion(
    '灯灯：常见的液体温度计，是利用液体的哪种性质来指示温度的？',
    options: ['热胀冷缩', '导电性', '磁性', '透光性'],
    correctIndex: 0,
  ),
  TemperatureConceptQuestion(
    '灯灯：标准大气压下，规定冰水混合物的温度为多少？',
    options: ['0 ℃', '4 ℃', '37 ℃', '-10 ℃'],
    correctIndex: 0,
  ),
  TemperatureConceptQuestion(
    '灯灯：标准大气压下，沸水的温度为多少？',
    options: ['0 ℃', '37 ℃', '100 ℃', '212 ℃'],
    correctIndex: 2,
  ),
  TemperatureConceptQuestion(
    '灯灯：用温度计测量液体温度时，下列做法哪一项是正确的？',
    options: [
      '把玻璃泡紧贴容器底部',
      '玻璃泡全部浸入被测液体中，且不碰到容器底或容器壁',
      '温度计的示数超过量程也能测',
      '读数时把温度计从液体中取出来看',
    ],
    correctIndex: 1,
  ),
  TemperatureConceptQuestion(
    '灯灯：某温度计的示数是 -5 ℃，它表示的温度比 0 ℃ 高还是低？',
    options: ['高', '低', '相等', '无法判断'],
    correctIndex: 1,
  ),
];
