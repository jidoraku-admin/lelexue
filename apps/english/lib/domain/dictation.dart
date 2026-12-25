import 'dart:math';

/// 听写条目（EN-T-292，设计 docs/product/english-dictation-design.md）。
class DictationItem {
  const DictationItem({
    required this.text,
    required this.zh,
    required this.isWord,
  });

  /// 翻卡显示的正确写法，也是语音索引键。
  final String text;
  final String zh;
  final bool isWord;
}

/// 句子的中文意思（自写，不含课本原文）。
const Map<String, String> _sentenceZh = {
  'Hello!': '你好！',
  "What's your name?": '你叫什么名字？',
  'Nice to meet you.': '很高兴认识你。',
  'Nice to meet you too.': '我也很高兴认识你。',
};

/// 由单元数据（words、sentences）和语音索引构建可听写条目。
/// 无语音的条目不入组；含「___」的模板句不入组，「/」两侧拆成独立短句。
List<DictationItem> buildDictationPool(
  Map<String, dynamic> unitJson,
  Set<String> audioKeys,
) {
  final out = <DictationItem>[];
  for (final w in (unitJson['words'] as List? ?? const [])) {
    final m = w as Map;
    final en = m['en'] as String;
    if (audioKeys.contains(en)) {
      out.add(DictationItem(text: en, zh: m['zh'] as String, isWord: true));
    }
  }
  final seen = <String>{};
  for (final s in (unitJson['sentences'] as List? ?? const [])) {
    for (final part in (s as String).split('/')) {
      final t = part.trim();
      if (t.isEmpty || t.contains('___') || !seen.add(t)) continue;
      final zh = _sentenceZh[t];
      if (zh == null || !audioKeys.contains(t)) continue;
      out.add(DictationItem(text: t, zh: zh, isWord: false));
    }
  }
  return out;
}

/// 取 [size] 个，词与短句交替、同组不重复、不连续三个同类。
/// [preferred] 里的词（本单元答错过的）优先。
List<DictationItem> pickDictationSet(
  List<DictationItem> pool, {
  Set<String> preferred = const {},
  int size = 5,
  Random? random,
}) {
  final rnd = random ?? Random();
  List<DictationItem> shuffled(bool word) {
    final l = pool.where((e) => e.isWord == word).toList()..shuffle(rnd);
    l.sort(
      (a, b) =>
          (preferred.contains(a.text) ? 0 : 1) -
          (preferred.contains(b.text) ? 0 : 1),
    );
    return l;
  }

  final words = shuffled(true);
  final sents = shuffled(false);
  final out = <DictationItem>[];
  var wantWord = true;
  while (out.length < size && (words.isNotEmpty || sents.isNotEmpty)) {
    final first = wantWord ? words : sents;
    final src = first.isNotEmpty ? first : (wantWord ? sents : words);
    out.add(src.removeAt(0));
    wantWord = !wantWord;
  }
  return out;
}

/// 一组听写的状态：「再练一次」的词放到末尾，最多再出现一次。
class DictationSession {
  DictationSession(List<DictationItem> items, {List<int>? queue})
    : items = List.unmodifiable(items),
      _queue = queue ?? List<int>.generate(items.length, (i) => i);

  final List<DictationItem> items;
  final List<int> _queue;
  int position = 0;

  /// 恢复用：队列（词序号）。
  List<int> get queue => List.unmodifiable(_queue);
  bool get done => position >= _queue.length;
  DictationItem? get current => done ? null : items[_queue[position]];

  /// 孩子自己判断：写对了 / 再练一次。已是第二次出现则放行。
  void next({required bool retry}) {
    if (done) return;
    final idx = _queue[position];
    final times = _queue.where((i) => i == idx).length;
    if (retry && times < 2) _queue.add(idx);
    position++;
  }

  /// 「今天写了 N 个」：本组词数。
  int get writtenCount => items.length;

  /// 一次就写对的个数：没被放进「再练一次」的词（队列里只出现一次）。
  int get firstTryCorrect {
    var n = 0;
    for (var i = 0; i < items.length; i++) {
      if (_queue.where((q) => q == i).length == 1) n++;
    }
    return n;
  }
}
