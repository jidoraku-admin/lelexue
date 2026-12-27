import 'package:shared/read_along/read_along.dart';

/// 整句跟读加反馈（R10）的一句：英文、中文意思。
class ReadAlongScoreItem {
  const ReadAlongScoreItem({
    required this.id,
    required this.en,
    required this.zh,
  });
  final String id;
  final String en;
  final String zh;
}

/// 整句跟读一局的进度（纯 Dart）。只给鼓励，不扣分、不排名；
/// 读得「像」（good 及以上）算学会；最低档可重来，连续两次最低档自动降档：
/// 记为「先听会了」并进入下一句，不卡住。无评分能力时用 [confirmSelf] 自评推进。
class ReadAlongScoreRound {
  ReadAlongScoreRound(this.items, {this.maxLowTries = 2});

  final List<ReadAlongScoreItem> items;
  final int maxLowTries;

  int _index = 0;
  int _lowTries = 0;
  int _firstTry = 0;
  bool _triedCurrent = false;
  final List<ReadAlongScoreItem> _learned = [];
  ReadAlongResult? _last;

  int get total => items.length;
  int get index => _index;
  bool get finished => _index >= items.length;
  ReadAlongScoreItem get current => items[_index];
  ReadAlongResult? get lastResult => _last;

  /// 首次就读得像的句数（用于结算星级，只增不减）。
  int get firstTryCorrect => _firstTry;

  /// 学会的句子（读得像，或降档后先听会）。
  List<ReadAlongScoreItem> get learned => List.unmodifiable(_learned);

  /// 提交一次评分结果；返回是否进入了下一句。
  bool submit(ReadAlongResult result) {
    if (finished) return false;
    _last = result;
    final first = !_triedCurrent;
    _triedCurrent = true;
    if (result.tier != ReadAlongTier.keepTrying) {
      if (first) _firstTry++;
      return _advance();
    }
    _lowTries++;
    if (_lowTries >= maxLowTries) return _advance(); // 降档：不卡住
    return false;
  }

  /// 没有评分能力时：学生听过示范、跟读后自己点「读好了」。
  bool confirmSelf() {
    if (finished) return false;
    _last = null;
    if (!_triedCurrent) _firstTry++;
    return _advance();
  }

  /// 无评分能力的「听后选句子」选错一次：这一句不再算「一次就会」。
  void noteMiss() => _triedCurrent = true;

  bool _advance() {
    _learned.add(current);
    _index++;
    _lowTries = 0;
    _triedCurrent = false;
    return true;
  }
}
