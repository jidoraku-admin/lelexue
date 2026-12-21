// CH-86 要求页 05：短文按句切分（。！？ 结尾，保留标点）。

const _enders = {'。', '！', '？', '!', '?'};
const _openQuotes = {'“', '‘', '「', '『'};
const _closeQuotes = {'”', '’', '」', '』', '）', ')'};

/// 按 。！？ 切分，保留标点。
/// - 省略号（……）不是句末，不切；
/// - 句末标点后紧跟的收尾引号并入本句；
/// - 引号内的句末标点不切，等引号收尾后再切。
List<String> splitSentences(String passage) {
  final out = <String>[];
  final buf = StringBuffer();
  final chars = passage.runes.map(String.fromCharCode).toList();
  var quote = 0;
  for (var i = 0; i < chars.length; i++) {
    final c = chars[i];
    buf.write(c);
    if (_openQuotes.contains(c)) quote++;
    if (_closeQuotes.contains(c) && quote > 0) quote--;
    if (!_enders.contains(c)) continue;
    // 吞掉连续的句末标点与收尾引号。
    while (i + 1 < chars.length &&
        (_enders.contains(chars[i + 1]) ||
            _closeQuotes.contains(chars[i + 1]))) {
      i++;
      buf.write(chars[i]);
      if (_closeQuotes.contains(chars[i]) && quote > 0) quote--;
    }
    if (quote > 0) continue;
    final s = buf.toString().trim();
    if (s.isNotEmpty) out.add(s);
    buf.clear();
  }
  final rest = buf.toString().trim();
  if (rest.isNotEmpty) out.add(rest);
  return out;
}
