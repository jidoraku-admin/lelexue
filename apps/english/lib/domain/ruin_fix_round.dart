import 'dart:math';

/// 遗迹修复（EN-T-622 重做）：石板上是一段短对话，缺了 1–2 句；
/// 从候选句里选回缺的句子（候选里有干扰句）。放错只提示，不亮答案，可以再选。
class RuinSlab {
  const RuinSlab({
    required this.id,
    required this.title,
    required this.lines,
    required this.gaps,
    required this.distractors,
  });

  final String id;
  final String title;
  final List<String> lines;

  /// 缺句的下标（对应 [lines]）。
  final List<int> gaps;
  final List<String> distractors;
}

/// 解析 ruin_fix.json 某个单元；结构不合格的石板跳过。
List<RuinSlab> ruinSlabsFromJson(Map<String, dynamic> json, String unitKey) {
  final out = <RuinSlab>[];
  final u = (json['units'] as Map?)?[unitKey] as Map?;
  for (final raw in (u?['slabs'] as List? ?? const [])) {
    if (raw is! Map) continue;
    final lines = raw['lines'];
    final gaps = raw['gaps'];
    if (raw['id'] is! String ||
        lines is! List ||
        lines.length < 3 ||
        gaps is! List ||
        gaps.isEmpty ||
        gaps.any((g) => g is! int || g < 0 || g >= lines.length)) {
      continue;
    }
    out.add(
      RuinSlab(
        id: raw['id'] as String,
        title: raw['title'] as String? ?? '',
        lines: [for (final l in lines) '$l'],
        gaps: List<int>.from(gaps),
        distractors: [
          for (final d in (raw['distractors'] as List? ?? [])) '$d',
        ],
      ),
    );
  }
  return out;
}

enum RuinPick { correct, wrong, ignored }

class RuinFixRound {
  RuinFixRound(this.slabs, {int seed = 0}) {
    final rnd = Random(seed);
    _pool = [
      for (final s in slabs)
        ([...s.gaps.map((g) => s.lines[g]), ...s.distractors]..shuffle(rnd)),
    ];
    _filled = [for (final _ in slabs) <int, String>{}];
    _wrongs = List.filled(slabs.length, 0);
    _selected = slabs.isEmpty ? -1 : slabs.first.gaps.first;
  }

  final List<RuinSlab> slabs;
  late final List<List<String>> _pool;
  late final List<Map<int, String>> _filled;
  late final List<int> _wrongs;
  int _current = 0;
  int _selected = -1;

  int get index => _current;
  int get total => slabs.length;
  bool get finished => _current >= slabs.length;
  RuinSlab? get slab => finished ? null : slabs[_current];

  /// 候选句（还没放进缺口的）。
  List<String> get candidates => finished
      ? const []
      : [
          for (final c in _pool[_current])
            if (!_filled[_current].values.contains(c)) c,
        ];

  /// 当前选中的缺口（下标对应 lines）；全补好后为 -1。
  int get selectedGap => _selected;

  /// 这个缺口里已经放好的句子，没放返回 null。
  String? filled(int line) => finished ? null : _filled[_current][line];
  bool get slabDone =>
      !finished && _filled[_current].length == slabs[_current].gaps.length;

  int get wrongOnSlab => finished ? 0 : _wrongs[_current];

  /// 一次就修好（没放错过）的石板数。
  int get cleanCount {
    var n = 0;
    for (var i = 0; i < slabs.length; i++) {
      if (_wrongs[i] == 0 && _filledAll(i)) n++;
    }
    return n;
  }

  bool _filledAll(int i) => _filled[i].length == slabs[i].gaps.length;

  /// 点选一个缺口（只能选还没补好的）。
  void selectGap(int line) {
    if (finished) return;
    if (slabs[_current].gaps.contains(line) &&
        !_filled[_current].containsKey(line)) {
      _selected = line;
    }
  }

  /// 把候选句放进选中的缺口。
  RuinPick place(String candidate) {
    if (finished || slabDone || _selected < 0) return RuinPick.ignored;
    if (!candidates.contains(candidate)) return RuinPick.ignored;
    final s = slabs[_current];
    if (s.lines[_selected] != candidate) {
      _wrongs[_current]++;
      return RuinPick.wrong;
    }
    _filled[_current][_selected] = candidate;
    final next = s.gaps.where((g) => !_filled[_current].containsKey(g));
    _selected = next.isEmpty ? -1 : next.first;
    return RuinPick.correct;
  }

  /// 修好后进入下一块石板。
  void next() {
    if (!slabDone) return;
    _current++;
    _selected = finished ? -1 : slabs[_current].gaps.first;
  }
}
