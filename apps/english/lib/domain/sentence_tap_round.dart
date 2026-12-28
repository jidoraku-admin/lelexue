import 'dart:math';

import 'lesson_scope.dart';

/// 点词成句的一个句子：英文整句、中文意思；音频 id 即整句文本。
class SentenceTapItem {
  const SentenceTapItem({required this.id, required this.en, required this.zh});

  final String id;
  final String en;
  final String zh;

  /// 按空白切成词卡（标点跟在词后）。
  List<String> get words =>
      en.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
}

/// 点词成句一局（EN-T-398）：纯 Dart，无 Flutter 依赖。
/// 听句子，按顺序点掉落的词卡拼回整句；点错只提示、不扣分、不计时；
/// 同一句点错 2 次自动亮出下一张该点的词卡（降档，只升不降）。
class SentenceTapRound {
  SentenceTapRound({required List<SentenceTapItem> items, this.seed = 0})
    : items = List.unmodifiable(items) {
    if (items.isEmpty) throw ArgumentError('至少一个句子');
    _startItem();
  }

  static const int minWords = 3;
  static const int maxWords = 8;
  static const int hintAfter = 2;

  final List<SentenceTapItem> items;
  final int seed;

  int index = 0;
  int totalWrong = 0;
  int wrongInItem = 0;
  int hintsUsed = 0;
  final List<SentenceTapItem> learned = [];

  /// 本句词卡（已打乱）与每张是否已点掉。
  late List<String> cards;
  late List<bool> used;

  /// 已按顺序点对的词数。
  int placed = 0;

  SentenceTapItem get current => items[index];
  int get total => items.length;
  bool get itemDone => placed >= current.words.length;
  bool get isFinished => index >= items.length - 1 && itemDone;

  /// 「A and B.」这样结尾的并列句：A、B 两个词的序号（B 是最后一词）；否则 null。
  /// 并列的两个词先点哪个都对（重玩复验：I like brown and purple. 不该判错）。
  ({int p, int q})? get _conj {
    final w = current.words;
    if (w.length < 4) return null;
    final and = w[w.length - 2].toLowerCase();
    if (and != 'and') return null;
    final p = w.length - 3, q = w.length - 1;
    if (w[p] == w[q]) return null;
    return (p: p, q: q);
  }

  /// 本句并列词已按「先 B 后 A」点了。
  bool _swapped = false;

  /// 目前要求的点词顺序：并列词换过序时 A、B 对调。
  List<String> get _order {
    final w = current.words;
    final c = _conj;
    if (!_swapped || c == null) return w;
    final o = List.of(w);
    o[c.p] = w[c.q];
    o[c.q] = w[c.p];
    return o;
  }

  /// 已拼出的前半句（并列词换序后，标点仍留在句末）。
  List<String> get built {
    final shown = List.of(_order.sublist(0, placed));
    final c = _conj;
    if (_swapped && c != null) {
      final w = current.words;
      final tail = RegExp(r'[.,?!]+$').firstMatch(w[c.q])?.group(0) ?? '';
      if (placed > c.p) {
        shown[c.p] = w[c.q].replaceFirst(RegExp(r'[.,?!]+$'), '');
      }
      if (placed > c.q) shown[c.q] = '${w[c.p]}$tail';
    }
    return shown;
  }

  /// 下一张该点的词卡序号（相同文字的词卡任取第一张未用的）；本句已完成返回 null。
  int? get nextCard {
    if (itemDone) return null;
    final want = _order[placed];
    for (var i = 0; i < cards.length; i++) {
      if (!used[i] && cards[i] == want) return i;
    }
    return null;
  }

  /// 点一张词卡。返回是否点对；点错不扣分。已点掉的卡或本句已完成返回 false 且不计错。
  bool tap(int card) {
    if (itemDone || card < 0 || card >= cards.length || used[card]) {
      return false;
    }
    final c = _conj;
    if (c != null && !_swapped && placed == c.p) {
      // 并列的两个词：先点 B 也对，之后 A、B 对调。
      if (cards[card] == current.words[c.q]) _swapped = true;
    }
    if (cards[card] == _order[placed]) {
      used[card] = true;
      placed++;
      if (itemDone) learned.add(current);
      return true;
    }
    wrongInItem++;
    totalWrong++;
    return false;
  }

  /// 点错够 [hintAfter] 次后，自动亮出下一张该点的词卡。
  bool get autoHint => !itemDone && wrongInItem >= hintAfter;

  /// 点「提示」：返回要亮出的词卡序号（不扣分）。
  int? hint() {
    final n = nextCard;
    if (n != null) hintsUsed++;
    return n;
  }

  void next() {
    if (!itemDone || index >= items.length - 1) return;
    index++;
    _startItem();
  }

  void _startItem() {
    final w = current.words;
    cards = List.of(w);
    // 打乱到与原顺序不同（词卡不全相同时）。
    final rnd = Random(seed * 31 + index);
    for (var tries = 0; tries < 8; tries++) {
      cards.shuffle(rnd);
      if (cards.join(' ') != w.join(' ')) break;
    }
    used = List.filled(cards.length, false);
    _swapped = false;
    placed = 0;
    wrongInItem = 0;
  }
}

/// 从 sentence_tap.json 的 `units[<unitKey>].items` 取句子，代码里不写死任何课的内容。
/// 缺单元返回空；词数不在 [SentenceTapRound.minWords]..[SentenceTapRound.maxWords]、
/// 缺中文意思或重复的句子跳过。一局取 [count] 句，按 [seed] 确定性打乱。
List<SentenceTapItem> sentenceTapItemsFromJson(
  Map<String, dynamic> json,
  String unitKey, {
  int seed = 0,
  int count = 5,
  int? lesson,
}) {
  final u = (json['units'] as Map?)?[unitKey] as Map?;
  if (u == null) return const [];
  final out = <SentenceTapItem>[];
  final tags = <String, int?>{};
  final seen = <String>{};
  final seenEn = <String>{};
  for (final raw in (u['items'] as List? ?? const [])) {
    if (raw is! Map) continue;
    final id = raw['id'] as String?;
    final en = (raw['en'] as String?)?.trim();
    final zh = (raw['zh'] as String?)?.trim();
    if (id == null || id.isEmpty || en == null || en.isEmpty) continue;
    if (zh == null || zh.isEmpty || !seen.add(id)) continue;
    final item = SentenceTapItem(id: id, en: en, zh: zh);
    final n = item.words.length;
    if (n < SentenceTapRound.minWords || n > SentenceTapRound.maxWords) {
      continue;
    }
    // 同一单元里英文相同的句子只留一个（避免一局里出现同一句两次）。
    if (!seenEn.add(en.toLowerCase())) continue;
    out.add(item);
    tags[id] = lessonTagOf(raw);
  }
  // 给了课号：只出本课和已学过各课的句子，本课在前，不够用前面课补（EN-T-469）。
  if (lesson != null) {
    return scopeByLesson<SentenceTapItem>(
      out,
      lesson,
      (i) => tags[i.id],
      seed: seed,
    ).take(count).toList();
  }
  out.shuffle(Random(seed));
  return out.take(count).toList();
}
