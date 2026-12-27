import 'dart:math';

import 'unit.dart';

/// 遮词自测（EN-T-604）：先看词，再遮住一面，从 3 个里选回来；一局最多 [count] 个词。
/// 选错给一句提示可再选，错满 [maxWrong] 次就亮出答案；只有一次就选对的才算「一次做对」。
class CoverWordRound {
  CoverWordRound(
    List<Word> words, {
    required this.coverZh,
    int seed = 0,
    int count = 6,
    this.maxWrong = 2,
    this.spell = false,
  }) {
    final rnd = Random(seed);
    // 遮英文时，首字母大写的词（如 Miss）一眼就能排除，不拿来出题。
    final usable = coverZh
        ? words
        : words.where((w) => !_startsUpper(w.en)).toList();
    var base = usable.length >= 6 ? usable : words;
    // 拼写版（EN-T-652）：遮英文时看着中文和图把单词拼出来，只出纯字母词。
    final spellable = base
        .where(
          (w) => _spellable(w.en) && !_picWeak.contains(w.en.toLowerCase()),
        )
        .toList();
    final doSpell = spell && !coverZh && spellable.length >= 4;
    if (doSpell) base = spellable;
    final shuffled = [...base]..shuffle(rnd);
    // 同一局不出意思相近、图也相近的词（dad 与 father、grandpa 与 grandfather），EN-T-668。
    final pool = <Word>[];
    for (final w in shuffled) {
      if (pool.length >= count) break;
      if (pool.any((p) => _clash(p, w))) continue;
      pool.add(w);
    }
    items = [for (final w in pool) _item(w, base, rnd, doSpell)];
  }

  /// 配图表达不出来的虚词、动词、形容词（图弱或几个词同图），不用来按图选 / 看图拼。
  static const _picWeak = {
    'new', 'us', 'them', 'need', 'give', 'can', 'say', 'have', 'like', 'go', //
    'make', 'some', 'good', 'nice', 'help', 'share', 'name', 'me', 'year',
    'old', 'animal', 'big', 'small', 'cute', 'fast', 'tall', 'plant',
  };

  /// 家人词：图是同款小人只换衣服颜色，按图选分不清。
  static const _family = {
    'mother',
    'father',
    'sister',
    'brother',
    'aunt',
    'uncle',
    'grandmother',
    'grandfather',
    'grandma',
    'grandpa',
    'mum',
    'dad',
    'cousin',
    'baby',
  };

  /// 这个词按图选 / 看图拼不合适。
  static bool pictureWeak(String en) =>
      _picWeak.contains(en.toLowerCase()) || _family.contains(en.toLowerCase());

  /// 拼写版：true 时遮英文那面改成点字母拼词。
  final bool spell;

  static bool _spellable(String en) => RegExp(r'^[a-z]{2,10}$').hasMatch(en);

  CoverWordItem _item(Word w, List<Word> base, Random rnd, bool doSpell) {
    if (doSpell) {
      const abc = 'abcdefghijklmnopqrstuvwxyz';
      final letters = w.en.split('');
      final decoys = <String>[];
      final pool = abc.split('')..shuffle(rnd);
      for (final c in pool) {
        if (decoys.length >= 2) break;
        if (!letters.contains(c)) decoys.add(c);
      }
      final tiles = [...letters, ...decoys]..shuffle(rnd);
      return CoverWordItem(w, const [], optionWords: const [], tiles: tiles);
    }
    final opts = _options(w, base, rnd);
    final byAnswer = {for (final x in base) _answer(x): x};
    return CoverWordItem(
      w,
      opts,
      optionWords: [for (final o in opts) byAnswer[o] ?? w],
    );
  }

  /// true：遮住中文（看英文选意思）；false：遮住英文（看中文选单词）。
  final bool coverZh;
  final int maxWrong;
  late final List<CoverWordItem> items;
  int index = 0;
  int firstTry = 0;
  int _wrong = 0;
  bool revealed = false;

  static bool _startsUpper(String t) =>
      t.isNotEmpty && t[0] != t[0].toLowerCase() && t[0] == t[0].toUpperCase();

  static const _synonyms = [
    {'mother', 'mum', 'mom'},
    {'father', 'dad'},
    {'grandmother', 'grandma'},
    {'grandfather', 'grandpa'},
  ];

  static Set<String> _zhTokens(String zh) =>
      zh.split(RegExp(r'[；;，,、/ ]')).where((t) => t.isNotEmpty).toSet();

  /// 两个词意思相近（同组同义词，或中文释义有重叠）：不能放在同一道三选一里。
  static bool _clash(Word a, Word b) {
    final x = a.en.toLowerCase(), y = b.en.toLowerCase();
    for (final g in _synonyms) {
      if (g.contains(x) && g.contains(y)) return true;
    }
    return _zhTokens(a.zh).intersection(_zhTokens(b.zh)).isNotEmpty;
  }

  String _answer(Word w) => coverZh ? w.zh : w.en;

  List<String> _options(Word target, List<Word> all, Random rnd) {
    final seen = <String>{_answer(target)};
    final others = [...all]..shuffle(rnd);
    final opts = <String>[_answer(target)];
    final picked = <Word>[target];
    for (final o in others) {
      if (opts.length >= 3) break;
      if (picked.any((p) => _clash(p, o))) continue;
      if (seen.add(_answer(o))) {
        opts.add(_answer(o));
        picked.add(o);
      }
    }
    opts.shuffle(rnd);
    return opts;
  }

  // ---- 拼写版状态 ----
  String filled = '';
  final Set<int> usedTiles = {};
  int _posMiss = 0;
  bool get isSpell => !finished && items[index].tiles.isNotEmpty;
  List<String> get tiles => items[index].tiles;

  /// 点第 [i] 张字母牌：是下一个字母就填进去；填满整词就翻开。返回是否点对。
  bool tapTile(int i) {
    if (finished || revealed || !isSpell || usedTiles.contains(i)) return false;
    final want = current.en[filled.length];
    if (tiles[i] != want) {
      _wrong++;
      _posMiss++;
      return false;
    }
    usedTiles.add(i);
    filled += want;
    _posMiss = 0;
    if (filled.length == current.en.length) {
      if (_wrong == 0) firstTry++;
      revealed = true;
    }
    return true;
  }

  /// 在同一个位置错满 2 次后，提示该点哪张牌。
  int? get hintTile {
    if (!isSpell || revealed || _posMiss < 2) return null;
    final want = current.en[filled.length];
    for (var i = 0; i < tiles.length; i++) {
      if (!usedTiles.contains(i) && tiles[i] == want) return i;
    }
    return null;
  }

  int get total => items.length;
  bool get finished => index >= items.length;
  Word get current => items[index].word;
  List<String> get options => items[index].options;
  String get shown => coverZh ? current.en : _hideLatin(current.zh);

  /// 遮英文时，中文释义括号里带英文例子（如「我们（作宾语，如 help us）」）会把答案送出去，
  /// 去掉含英文字母的括号注释，只留中文意思。
  static String _hideLatin(String zh) {
    final out = zh
        .replaceAll(RegExp(r'[（(][^）)]*[A-Za-z][^）)]*[）)]'), '')
        .trim();
    return out.isEmpty ? zh : out;
  }

  String get answer => _answer(current);
  int get wrongOnThis => _wrong;

  /// 选了第 [i] 个：对了或亮出答案后才算这一个做完（[revealed]）。
  /// 返回 true 表示选对。
  bool pick(int i) {
    if (finished || revealed) return false;
    final ok = options[i] == answer;
    if (ok) {
      if (_wrong == 0) firstTry++;
      revealed = true;
      return true;
    }
    _wrong++;
    if (_wrong >= maxWrong) revealed = true;
    return false;
  }

  /// 选错后的一句提示：答案是中文给第一个字，答案是英文给首字母和字母数。
  String get hint {
    final a = answer;
    if (a.isEmpty) return '';
    if (coverZh && a.runes.length == 1) return '提示：答案只有 1 个字，再想想这个词的意思。';
    return coverZh
        ? '提示：答案的第一个字是「${String.fromCharCode(a.runes.first)}」。'
        : '提示：答案以「${a[0]}」开头，一共 ${a.length} 个字母。';
  }

  void next() {
    if (!revealed) return;
    index++;
    _wrong = 0;
    revealed = false;
    filled = '';
    usedTiles.clear();
    _posMiss = 0;
  }
}

class CoverWordItem {
  CoverWordItem(
    this.word,
    this.options, {
    this.optionWords = const [],
    this.tiles = const [],
  });
  final Word word;
  final List<String> options;

  /// 每个选项对应的词（遮中文时按图选意思用）。
  final List<Word> optionWords;

  /// 拼写版的字母牌（词的字母加 2 个干扰字母，已打乱）；空表示不是拼写题。
  final List<String> tiles;
}
