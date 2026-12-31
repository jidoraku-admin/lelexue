import 'package:shared/widgets/widgets.dart' show settlementStars;

// 连对计数（CH-RV-92 第 4 节：连击只做文字，不闪烁，不扣分）。
//
// 答对 +1，答错清零；连对 2 题起在反馈文字后追加「已连对 N 题」。
class Streak {
  int _count = 0;
  int _best = 0;
  int _wrongRun = 0;

  int get count => _count;

  /// 本组最长连对（reset 清零）。
  int get best => _best;

  /// 连续答错次数（答对清零）。
  int get wrongRun => _wrongRun;

  /// 连错 2 题起，下一题降档给提示（CH-RV-92 第 6 节第 5 条）。
  bool get needsHint => _wrongRun >= 2;

  /// [retry] 为真表示这是答错过的题重做答对：不算连对（连对只数一次就答对的题）。
  void hit({bool retry = false}) {
    _wrongRun = 0;
    if (retry) return;
    _count++;
    if (_count > _best) _best = _count;
  }

  void miss() {
    _count = 0;
    _wrongRun++;
  }

  void reset() {
    _count = 0;
    _wrongRun = 0;
    _best = 0;
  }

  /// 组末小结文字（先说学会了什么，CH-RV-92 第 4 节）。
  /// 传了 [firstTry]（一次答对的题数）且没过关（不足 1 星）时返回空串：不说「学会了」，也不写连对。
  String summary(int total, {int? firstTry}) {
    if (firstTry != null && settlementStars(firstTry, total) < 1) return '';
    return '这组你学会了 $total 道题${_best >= 2 ? '，最长连对 $_best 题' : ''}';
  }

  /// 给「对了！」之类的反馈追加连对文字；连对不足 2 题时原样返回。
  String decorate(String base) => _count >= 2 ? '$base 已连对 $_count 题' : base;
}
