// 第五章 透镜及其应用 · 概念关「透镜」题目（原创，共 5 题）。
//
// 教材依据：人教版八年级上册第五章第 1 节 p.121–122（凸透镜会聚光线，凹透镜发散光线），
// 见 docs/data/physics-g8a-ch02-06-knowledge-check.md。情境与选项为原创，不入库教材原文。
// 设计依据：docs/product/physics.md 第 6.4 节（第五章第 1 节，概念关，1★）。
// 玩法：本关用选择题（设计稿写作「配对、选择」，首版先做选择）。

class LensConceptQuestion {
  const LensConceptQuestion(
    this.prompt, {
    required this.options,
    required this.correctIndex,
  });

  final String prompt;
  final List<String> options;
  final int correctIndex;

  bool judge(int chosenIndex) => chosenIndex == correctIndex;
}

const List<LensConceptQuestion> ch05LensConceptQuestions = [
  LensConceptQuestion(
    '灯灯：一束平行光射向凸透镜，穿过透镜后，光线会怎样？',
    options: ['向外散开', '向一点汇聚', '方向完全不变', '被透镜吸收'],
    correctIndex: 1,
  ),
  LensConceptQuestion(
    '灯灯：想让平行光汇聚起来，应该选用哪一种器材？',
    options: ['凹透镜', '凸透镜', '平面镜', '直接用手电筒照射'],
    correctIndex: 1,
  ),
  LensConceptQuestion(
    '灯灯：用阳光照射凸透镜，白纸上会出现一个明亮的小光斑。这说明凸透镜对光有什么作用？',
    options: ['会聚光线', '发散光线', '吸收光线', '改变光的颜色'],
    correctIndex: 0,
  ),
  LensConceptQuestion(
    '灯灯：一束平行光射向凹透镜，穿过透镜后，光线会怎样？',
    options: ['向一点汇聚', '变得更加平行', '向外散开', '完全不偏折'],
    correctIndex: 2,
  ),
  LensConceptQuestion(
    '灯灯：比较凸透镜和凹透镜对光线的作用，下列说法正确的是哪一项？',
    options: ['凸透镜会聚光线，凹透镜发散光线', '凸透镜发散光线，凹透镜会聚光线', '两种透镜都会聚光线', '两种透镜都发散光线'],
    correctIndex: 0,
  ),
];
