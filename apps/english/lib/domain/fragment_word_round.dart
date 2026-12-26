/// 碎片拼词（EN-T-396 第一阶段）：上方列出本课目标词，下面散着碎片，
/// 按顺序点碎片拼出单词，拼好一个就划掉一个。不限时、不扣分、不会输。
class FragmentWord {
  const FragmentWord({required this.word, required this.zh});
  final String word;
  final String zh;
}

enum FragmentMove { ignored, accepted, wrong, wordDone, finished }

/// 把单词拆成碎片：长度 ≤3 拆成单个字母；更长的按每 2 个字母一片（末片可为 1 个）。
List<String> splitFragments(String word) {
  final w = word.trim().toLowerCase();
  if (w.isEmpty) return const [];
  final size = w.length <= 3 ? 1 : 2;
  final out = <String>[];
  for (var i = 0; i < w.length; i += size) {
    final end = i + size > w.length ? w.length : i + size;
    out.add(w.substring(i, end));
  }
  return out;
}

class FragmentWordRound {
  /// 一局默认 6 个词（EN-T-507）：[words] 先取 [count] 个，再按词长由短到长排，
  /// 后半局每个词多放一片干扰碎片。
  FragmentWordRound({required List<FragmentWord> words, int count = 6})
    : words = _byLength(words.take(count).toList()) {
    if (this.words.isEmpty) throw ArgumentError('words must not be empty');
    _load();
  }

  final List<FragmentWord> words;

  static List<FragmentWord> _byLength(List<FragmentWord> w) {
    final idx = {for (var i = 0; i < w.length; i++) w[i]: i};
    return [...w]..sort((a, b) {
      final c = a.word.length.compareTo(b.word.length);
      return c != 0 ? c : idx[a]!.compareTo(idx[b]!);
    });
  }

  /// 本词是否带干扰碎片：后半局的词（至少 4 个词的一局里）。
  bool get hasDistractor => words.length >= 4 && _index >= words.length ~/ 2;

  /// 干扰碎片：别的词里的碎片，且不在本词的碎片里（点它一定是错的）。
  String? _distractor() {
    final own = splitFragments(current.word).toSet();
    for (final w in words) {
      for (final f in splitFragments(w.word)) {
        if (!own.contains(f)) return f;
      }
    }
    return null;
  }

  int _index = 0;
  final List<String> _picked = [];
  List<String> _pool = [];
  final Set<int> _usedPool = {};
  int _hintCount = 0;
  final List<FragmentWord> learned = [];

  FragmentWord get current => words[_index];
  bool get isFinished => _index >= words.length;
  int get doneWords => learned.length;
  int get totalWords => words.length;
  String get built => _picked.join();
  List<String> get pool => List.unmodifiable(_pool);
  bool isUsed(int i) => _usedPool.contains(i);
  int get hintCount => _hintCount;

  void _load() {
    final frags = splitFragments(current.word);
    // 确定性打乱：反转顺序；若与原序相同（单片或回文）则轮转一位，保证碎片散着摆。
    var p = frags.reversed.toList();
    if (p.length > 1 && _same(p, frags)) p = [...p.skip(1), p.first];
    if (hasDistractor) {
      final d = _distractor();
      if (d != null) {
        p = [...p.take(p.length ~/ 2), d, ...p.skip(p.length ~/ 2)];
      }
    }
    _pool = p;
    _picked.clear();
    _usedPool.clear();
  }

  bool _same(List<String> a, List<String> b) {
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  /// 点碎片池第 [i] 片。对了就接上；错了不扣分，碎片弹回。
  FragmentMove pick(int i) {
    if (isFinished || i < 0 || i >= _pool.length || _usedPool.contains(i)) {
      return FragmentMove.ignored;
    }
    final target = splitFragments(current.word);
    if (_picked.length >= target.length) return FragmentMove.ignored;
    if (_pool[i] != target[_picked.length]) return FragmentMove.wrong;
    _picked.add(_pool[i]);
    _usedPool.add(i);
    if (_picked.length < target.length) return FragmentMove.accepted;
    learned.add(current);
    _index++;
    if (isFinished) return FragmentMove.finished;
    _load();
    return FragmentMove.wordDone;
  }

  /// 提示：下一片在碎片池里的位置（发光圈用）；无则 null。
  int? get hint {
    if (isFinished) return null;
    final next = splitFragments(current.word)[_picked.length];
    for (var i = 0; i < _pool.length; i++) {
      if (!_usedPool.contains(i) && _pool[i] == next) return i;
    }
    return null;
  }

  void useHint() => _hintCount++;
}

/// 从课的词表里取可拼的词（去重、只含字母、长度 2–10），不足 [minCount] 个返回 null。
List<FragmentWord>? fragmentWordsFrom(
  Iterable<({String en, String zh})> source, {
  int minCount = 3,
}) {
  final seen = <String>{};
  final out = <FragmentWord>[];
  final letters = RegExp(r'^[a-z]{2,10}$');
  for (final s in source) {
    final w = s.en.trim().toLowerCase();
    if (!letters.hasMatch(w) || !seen.add(w)) continue;
    out.add(FragmentWord(word: w, zh: s.zh));
  }
  return out.length < minCount ? null : out;
}
