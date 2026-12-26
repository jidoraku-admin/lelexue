import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// EN-T-459：U1 jp002 对话不用教材没有的 What's your name?，改 p4 句子。
void main() {
  test("U1 jp002 对话用课本 p4 句子，不含 What's your name?", () {
    final s = File('assets/data/pep/question_bank/unit1_judge_passage.json')
        .readAsStringSync();
    expect(s.contains("Mike: What's your name?"), isFalse);
    expect(s.contains("Mike: Hi! I'm Mike Black."), isTrue);
    expect(s.contains('Wu Binbin: Hi! My name is Wu Binbin.'), isTrue);
  });
}
