/// 题目查重（WBS 2.2，英语-08）。
///
/// 依据 docs/product/english-question-bank.md §2 第 4 条，任一情况即打回：
/// 1. 连续 8 个及以上词与任一来源相同；
/// 2. 选项与任一来源完全相同，或只替换了个别词；
/// 3. 题干与任一来源句式结构一致，只换了人名或数字。
library;

/// 一道待查题目（或一个来源）。
class DedupeItem {
  const DedupeItem({required this.stem, this.options = const []});
  final String stem;
  final List<String> options;
}

enum DedupeReason { sharedRun, sameOptions, sameStructure }

class DedupeHit {
  const DedupeHit(this.reason, this.sourceIndex);
  final DedupeReason reason;
  final int sourceIndex;
  @override
  String toString() => 'DedupeHit($reason, source=$sourceIndex)';
}

const int kSharedRunLimit = 8;

/// 按词切分：小写，去标点（词内撇号直接去掉），按空白分词。
List<String> tokenize(String text) {
  final cleaned = text
      .toLowerCase()
      .replaceAll("'", '')
      .replaceAll(RegExp(r'[^a-z0-9\s一-鿿]'), ' ');
  return cleaned.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
}

/// 两段词序列的最长公共连续词数。
int longestSharedRun(List<String> a, List<String> b) {
  var best = 0;
  var prev = List<int>.filled(b.length + 1, 0);
  for (var i = 1; i <= a.length; i++) {
    final cur = List<int>.filled(b.length + 1, 0);
    for (var j = 1; j <= b.length; j++) {
      if (a[i - 1] == b[j - 1]) {
        cur[j] = prev[j - 1] + 1;
        if (cur[j] > best) best = cur[j];
      }
    }
    prev = cur;
  }
  return best;
}

/// 句式骨架：数字换成 #，首字母大写的非句首词视为人名换成 N，其余词小写保留。
List<String> structureOf(String text) {
  final raw = text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
  final out = <String>[];
  for (var i = 0; i < raw.length; i++) {
    final w = raw[i].replaceAll(RegExp(r'[^A-Za-z0-9一-鿿]'), '');
    if (w.isEmpty) continue;
    if (RegExp(r'^\d+$').hasMatch(w)) {
      out.add('#');
    } else if (i > 0 && RegExp(r'^[A-Z][a-z]+$').hasMatch(w)) {
      out.add('N');
    } else {
      out.add(w.toLowerCase());
    }
  }
  return out;
}

bool _isSlot(String t) => t == 'N' || t == '#';

/// 骨架一致：逐词相同；句首词（可能是人名）允许不同，但句中须另有人名或数字位。
bool _sameShape(List<String> a, List<String> b) {
  if (a.length != b.length || !a.skip(1).any(_isSlot)) return false;
  return a.skip(1).join(' ') == b.skip(1).join(' ');
}

/// 选项相同或只替换个别词：规范化后相等，或词数相同（≥3）且仅一词不同。
bool _optionClose(String a, String b) {
  final x = tokenize(a), y = tokenize(b);
  if (x.isEmpty || y.isEmpty) return false;
  if (x.join(' ') == y.join(' ')) return true;
  if (x.length != y.length || x.length < 3) return false;
  var diff = 0;
  for (var i = 0; i < x.length; i++) {
    if (x[i] != y[i]) diff++;
  }
  return diff <= 1;
}

bool _sameOptionSet(List<String> a, List<String> b) {
  if (a.isEmpty || a.length != b.length) return false;
  final rest = List<String>.of(b);
  for (final o in a) {
    final k = rest.indexWhere((p) => _optionClose(o, p));
    if (k < 0) return false;
    rest.removeAt(k);
  }
  return true;
}

/// 比对一道新题与全部来源，返回所有命中；空列表表示通过查重。
List<DedupeHit> checkDuplicate(DedupeItem item, List<DedupeItem> sources) {
  final hits = <DedupeHit>[];
  final stemShape = structureOf(item.stem);
  for (var i = 0; i < sources.length; i++) {
    final s = sources[i];
    var run = 0;
    for (final t in [item.stem, ...item.options]) {
      for (final u in [s.stem, ...s.options]) {
        final r = longestSharedRun(tokenize(t), tokenize(u));
        if (r > run) run = r;
      }
    }
    if (run >= kSharedRunLimit) hits.add(DedupeHit(DedupeReason.sharedRun, i));
    if (_sameOptionSet(item.options, s.options)) {
      hits.add(DedupeHit(DedupeReason.sameOptions, i));
    }
    final srcShape = structureOf(s.stem);
    if (stemShape.length >= 3 &&
        stemShape.length == srcShape.length &&
        _sameShape(stemShape, srcShape)) {
      hits.add(DedupeHit(DedupeReason.sameStructure, i));
    }
  }
  return hits;
}
