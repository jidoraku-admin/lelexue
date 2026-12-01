// 第一章 P4「选择参照物」题目（原创，共 5 题，用于 1★ 判定）。
//
// 教材依据：人教版八年级上册第一章第 2 节 p.24–p.25（运动与静止相对，结论随参照物而变）。
// 情境与选项为原创，不入库教材原文。

class FrameQuestion {
  const FrameQuestion(
    this.prompt, {
    required this.options,
    required this.correctIndex,
  });

  final String prompt;
  final List<String> options;
  final int correctIndex;

  bool judge(int chosenIndex) => chosenIndex == correctIndex;
}

const List<FrameQuestion> p4FrameQuestions = [
  FrameQuestion(
    '灯灯：坐在行驶列车里的乘客，以谁为参照物是静止的？',
    options: ['路边的树', '所乘列车的车厢', '铁轨旁的电线杆', '对面驶来的列车'],
    correctIndex: 1,
  ),
  FrameQuestion(
    '灯灯：站台上的人看到列车向前驶去，以谁为参照物，列车是运动的？',
    options: ['站台', '列车上的乘客', '列车的车厢', '列车的司机'],
    correctIndex: 0,
  ),
  FrameQuestion(
    '灯灯：甲、乙两车同向并排匀速行驶，速度相同。以乙车为参照物，甲车是运动的还是静止的？',
    options: ['运动的', '静止的'],
    correctIndex: 1,
  ),
  FrameQuestion(
    '灯灯：在匀速行驶的火车上，乘客看到窗外的树向后退，他选的参照物是什么？',
    options: ['窗外的树', '所乘的火车', '铁轨旁的电线杆', '路边的房屋'],
    correctIndex: 1,
  ),
  FrameQuestion(
    '灯灯：加油机与受油机在空中保持相对静止，下列说法正确的是？',
    options: [
      '以地面为参照物，加油机是静止的',
      '以受油机为参照物，加油机是静止的',
      '以加油机为参照物，受油机是运动的',
      '以地面为参照物，受油机是静止的',
    ],
    correctIndex: 1,
  ),
];
