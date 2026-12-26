import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// EN-T-459 resolution-english B1 S8/S9：不用教材之外的人物名与句子。
void main() {
  String read(String p) => File(p).readAsStringSync();

  test('S8 u01.jp002 / u03.jp004 人物用 Wu Binbin，不再出现 Sam', () {
    final u1 = read('assets/data/pep/question_bank/unit1_judge_passage.json');
    final u3 = read('assets/data/pep/question_bank/unit3_judge_passage.json');
    expect(u1.contains('Wu Binbin: I'), isTrue);
    expect(u3.contains('Wu Binbin: No'), isTrue);
    expect(u1.contains("Sam: I'm Sam."), isFalse);
    expect(u3.contains("Sam: No, I don't"), isFalse);
  });

  test('S8 附带：U1 jp004 人物不用 Sam（教材 p4 有 Mike Black）', () {
    final u1 = read('assets/data/pep/question_bank/unit1_judge_passage.json');
    expect(RegExp(r'\bSam\b').hasMatch(u1), isFalse);
  });

  test('S9 卡片例句：Come in. 与 I have a brother.', () {
    final c3 = read('assets/data/pep/cards/unit3.json');
    expect(c3.contains('Come in, please.'), isFalse);
    final c2 = read('assets/data/pep/cards/unit2.json');
    expect(c2.contains('"example": "I have a pen."'), isFalse);
    expect(c2.contains('"example": "I have a brother."'), isTrue);
  });
}
