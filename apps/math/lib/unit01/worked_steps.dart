// 答错后「正确做法」：把题干里的四则算式按运算顺序一步步写出来（如 9 + 4 × 6 = 9 + 24 = 33）。
// 只在算出的结果和题目标准答案一致时才给出，不一致（例如题干是文字应用题）就返回 null，不乱写。

/// 从题干里找算式并写出过程；找不到或结果与 [answer] 不符返回 null。
String? workedSteps(String prompt, String answer) {
  final m = RegExp(r'[0-9（）()][0-9\s+\-−×÷*/（）().]*[0-9）)]').allMatches(prompt);
  for (final x in m) {
    final src = x.group(0)!;
    if (!RegExp(r'[+\-−×÷*/]').hasMatch(src)) continue;
    final toks = _tokenize(src);
    if (toks == null) continue;
    final chain = <String>[_show(toks)];
    var cur = toks;
    var guard = 0;
    while (cur.length > 1 && guard++ < 20) {
      final next = _step(cur);
      if (next == null) break;
      cur = next;
      chain.add(_show(cur));
    }
    if (cur.length != 1 || chain.length < 2) continue;
    if (cur.first != answer.trim()) continue;
    return chain.join(' = ');
  }
  return null;
}

List<String>? _tokenize(String s) {
  final out = <String>[];
  final buf = StringBuffer();
  void flush() {
    if (buf.isNotEmpty) {
      out.add(buf.toString());
      buf.clear();
    }
  }

  for (final r in s.runes) {
    final c = String.fromCharCode(r);
    if (RegExp(r'[0-9.]').hasMatch(c)) {
      buf.write(c);
    } else if (c == ' ') {
      flush();
    } else if ('+-−×÷*/()（）'.contains(c)) {
      flush();
      out.add(switch (c) {
        '-' || '−' => '−',
        '*' => '×',
        '/' => '÷',
        '（' => '(',
        '）' => ')',
        _ => c,
      });
    } else {
      return null;
    }
  }
  flush();
  return out;
}

String _show(List<String> t) =>
    t.join(' ').replaceAll('( ', '(').replaceAll(' )', ')');

bool _isNum(String s) => double.tryParse(s) != null;

String? _calc(String a, String op, String b) {
  final x = int.tryParse(a), y = int.tryParse(b);
  if (x == null || y == null) return null;
  switch (op) {
    case '+':
      return '${x + y}';
    case '−':
      return '${x - y}';
    case '×':
      return '${x * y}';
    case '÷':
      return y == 0 || x % y != 0 ? null : '${x ~/ y}';
  }
  return null;
}

/// 算一步：先括号里（括号内按乘除再加减），再乘除（从左到右），最后加减。
List<String>? _step(List<String> t) {
  final open = t.lastIndexOf('(');
  if (open >= 0) {
    final close = t.indexOf(')', open);
    if (close < 0) return null;
    final inner = t.sublist(open + 1, close);
    if (inner.length == 1) {
      return [...t.sublist(0, open), inner.first, ...t.sublist(close + 1)];
    }
    final r = _step(inner);
    if (r == null) return null;
    // 括号里只剩一个数时，括号一并去掉，写成一步。
    if (r.length == 1) {
      return [...t.sublist(0, open), r.first, ...t.sublist(close + 1)];
    }
    return [...t.sublist(0, open + 1), ...r, ...t.sublist(close)];
  }
  var i = t.indexWhere((e) => e == '×' || e == '÷');
  if (i < 0) i = t.indexWhere((e) => e == '+' || e == '−');
  if (i <= 0 || i + 1 >= t.length) return null;
  if (!_isNum(t[i - 1]) || !_isNum(t[i + 1])) return null;
  final v = _calc(t[i - 1], t[i], t[i + 1]);
  if (v == null) return null;
  return [...t.sublist(0, i - 1), v, ...t.sublist(i + 2)];
}
