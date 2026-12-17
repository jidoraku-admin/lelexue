// 连对计数（CH-RV-92 第 4 节：连击只做文字，不闪烁，不扣分）。
//
// 答对 +1，答错清零；连对 2 题起在反馈文字后追加「已连对 N 题」。
class Streak {
  int _count = 0;

  int get count => _count;

  void hit() => _count++;

  void miss() => _count = 0;

  void reset() => _count = 0;

  /// 给「对了！」之类的反馈追加连对文字；连对不足 2 题时原样返回。
  String decorate(String base) => _count >= 2 ? '$base 已连对 $_count 题' : base;
}
