// 第四章 光现象 · 概念关「光的色散与色光」题目（原创，共 5 题）。
//
// 教材依据：人教版八年级上册第四章第 5 节 p.114–p.115（白光可分解为七色光；三原色光混合可得其他颜色）。
// 情境与选项为原创，不入库教材原文。设计依据：docs/product/physics.md 第 6.4 节（第四章第 5 节，概念关，1★）。
// 玩法：本关用选择题（与第二章概念关一致）。

class ColorConceptQuestion {
  const ColorConceptQuestion(
    this.prompt, {
    required this.options,
    required this.correctIndex,
  });

  final String prompt;
  final List<String> options;
  final int correctIndex;

  bool judge(int chosenIndex) => chosenIndex == correctIndex;
}

const List<ColorConceptQuestion> ch04ColorConceptQuestions = [
  ColorConceptQuestion(
    '灯灯：一束太阳光通过三棱镜后，在白色光屏上形成一条彩色光带。这种现象叫什么？',
    options: ['光的直线传播', '光的色散', '光的反射', '平面镜成像'],
    correctIndex: 1,
  ),
  ColorConceptQuestion(
    '灯灯：太阳光经三棱镜分解后，光带中七种色光按光谱顺序排列，正确的是哪一组？',
    options: [
      '红、橙、黄、绿、蓝、靛、紫',
      '红、黄、绿、蓝、橙、紫、靛',
      '红、绿、蓝、黄、紫、橙、靛',
      '蓝、紫、红、绿、黄、橙、靛',
    ],
    correctIndex: 0,
  ),
  ColorConceptQuestion(
    '灯灯：色光的三原色是哪三种颜色？',
    options: ['红、黄、蓝', '红、绿、蓝', '红、绿、紫', '红、橙、黄'],
    correctIndex: 1,
  ),
  ColorConceptQuestion(
    '灯灯：将红光与绿光按一定比例混合，屏幕上会出现哪种颜色的光？',
    options: ['蓝色', '黄色', '黑色', '紫色'],
    correctIndex: 1,
  ),
  ColorConceptQuestion(
    '灯灯：下列哪一个实验能说明白光是由多种色光组成的？',
    options: [
      '用三棱镜把白光分解出彩色光带',
      '用平面镜反射白光',
      '用凸透镜把白光会聚成一点',
      '让白光在空气中沿直线传播',
    ],
    correctIndex: 0,
  ),
];
