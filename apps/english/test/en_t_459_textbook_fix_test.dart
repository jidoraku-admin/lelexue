import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// EN-T-459：第二轮结论（resolution-english A2 第 1～3 条）防回归。
void main() {
  Map<String, dynamic> q(String unit, String id) {
    final bank = jsonDecode(File(
      'assets/data/pep/question_bank/${unit}_choose.json',
    ).readAsStringSync()) as Map<String, dynamic>;
    return (bank['questions'] as List)
        .cast<Map<String, dynamic>>()
        .firstWhere((e) => e['id'] == id);
  }

  String stem(Map<String, dynamic> m) => (m['stem'] as Map)['text'] as String;

  test('U4 ch016 / U6 ch022 题干不再说 chant 里问答', () {
    expect(stem(q('unit4', 'english.g3.pep.u04.ch016')),
        isNot(contains('chant')));
    final s = stem(q('unit6', 'english.g3.pep.u06.ch022'));
    expect(s, isNot(contains('chant')));
    expect(s, contains("Let's talk"));
  });

  test("U5 ch013 改为 Let's talk 与 It's green.，不再出现黑板", () {
    final m = q('unit5', 'english.g3.pep.u05.ch013');
    expect(stem(m), isNot(contains('黑板')));
    expect(stem(m), contains("Let's talk"));
    final opts = (m['options'] as List).map((o) => (o as Map)['text']).toList();
    expect(opts[(m['answer'] as Map)['index'] as int], "It's green.");
  });

  test('学页 u4-c、u5-c 不再把问答说成 chant', () {
    final u4 = File('assets/learn/pep/unit4.json').readAsStringSync();
    final u5 = File('assets/learn/pep/unit5.json').readAsStringSync();
    expect(u4, isNot(contains('chant 里反复问答水果')));
    expect(u5, isNot(contains('chant 里一边指颜色')));
  });
}
