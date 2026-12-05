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
