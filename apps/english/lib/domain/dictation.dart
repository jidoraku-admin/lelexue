import 'dart:math';

/// 听写条目：单词或短句（EN-T-292，设计见 docs/product/english-dictation-design.md）。
class DictationItem {
  const DictationItem(this.en, this.zh, {required this.isSentence});

  final String en;

  /// 卡面中文意思；短句没有词表释义时为空。
  final String zh;
  final bool isSentence;
}

/// 能整句听写的短句：不含「/」与「___」模板，且不超过 4 个词。
bool dictatableSentence(String s) {
  if (s.contains('/') || s.contains('___')) return false;
  final n = s.trim().split(RegExp(r'\s+')).length;
  return n >= 1 && n <= 4;
}

/// 组一组听写（默认 5 个）：无音频的不入组，词与短句交替，同组不重复。
List<DictationItem> buildDictationGroup(
  List<DictationItem> pool, {
  required bool Function(String en) hasAudio,
  Random? random,
  int size = 5,
}) {
  final rnd = random ?? Random();
  final ok = pool.where((e) => hasAudio(e.en)).toList();
  final words = ok.where((e) => !e.isSentence).toList()..shuffle(rnd);
  final sents = ok.where((e) => e.isSentence).toList()..shuffle(rnd);
  final out = <DictationItem>[];
  var wantWord = true;
  while (out.length < size && (words.isNotEmpty || sents.isNotEmpty)) {
    final src = wantWord
        ? (words.isNotEmpty ? words : sents)
        : (sents.isNotEmpty ? sents : words);
    out.add(src.removeLast());
    wantWord = !wantWord;
  }
  return out;
}

/// 一组听写的进度：只存英文条目文本与位置，不含个人信息（0077）。
class DictationSession {
  DictationSession(List<String> queue, {this.pos = 0, Set<String>? retried})
    : queue = List.of(queue),
      retried = retried ?? <String>{};

  factory DictationSession.fromJson(Map<String, dynamic> json) =>
      DictationSession(
        (json['queue'] as List).cast<String>(),
        pos: json['pos'] as int,
        retried: (json['retried'] as List).cast<String>().toSet(),
      );

  final List<String> queue;
  int pos;
  final Set<String> retried;

  bool get done => pos >= queue.length;
  String? get current => done ? null : queue[pos];

  /// 本组实际的词数（「再练」重复不计）。
  int get groupSize => queue.length - retried.length;

  void markRight() => pos++;

  /// 「再练一次」：放到本组末尾再听一遍，每个词最多再出现一次。
  void markAgain() {
    final w = queue[pos];
    if (retried.add(w)) queue.add(w);
    pos++;
  }

  Map<String, dynamic> toJson() => {
    'queue': queue,
    'pos': pos,
    'retried': retried.toList(),
  };
}
