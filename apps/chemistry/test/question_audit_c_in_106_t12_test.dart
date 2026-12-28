import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// C-IN-106 T12：教材 P121 只说含杂质计算以后再学，
// 碎片拼词 fw-u05-k007 与第五单元学页不再要求「只代入纯净物」。
const _dir = 'assets/rj/g9a';

void main() {
  test('T12 fw-u05-k007：目标不含「纯净物」，换成质量比', () {
    final all = jsonDecode(
      File('$_dir/data/chemistry_fragment_words.json').readAsStringSync(),
    );
    final text = jsonEncode(all);
    final start = text.indexOf('"id":"fw-u05-k007"');
    expect(start, greaterThan(0));
    final end = text.indexOf('"id":"fw-u04-k003"', start);
    final seg = text.substring(start, end);
    expect(seg, isNot(contains('纯净物')));
    expect(seg, isNot(contains('"纯","净","物"')));
    expect(seg, contains('"质","量","比"'));
  });

  test('T12 第五单元学页：不写「只代入纯净物」', () {
    final s = File('$_dir/learn/unit05.json').readAsStringSync();
    expect(s, isNot(contains('只代入纯净物')));
    expect(s, contains('设、写、找、列、答'));
  });
}
