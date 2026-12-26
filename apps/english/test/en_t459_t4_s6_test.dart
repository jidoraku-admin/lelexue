import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// EN-T-459 resolution-english A1 T4 / B1 S6：U3 Project/Self-check 按课本 p34–35，
// p33 的 lion/fast、small 题干与阅读页不用教材没有的 mouse / I see a。
void main() {
  String read(String p) => File(p).readAsStringSync();

  test('T4 U3 Project/Self-check 不再有「一页画一只动物」与 Do you have a pet 检查句', () {
    final q = read('assets/data/pep/question_bank/unit3_choose.json');
    expect(q.contains('一页画一只动物'), isFalse);
    expect(q.contains('从分好的动物组里选一组'), isTrue);
    expect(q.contains('我会向别人介绍我的宠物'), isTrue);
    final l = read('assets/learn/pep/unit3.json');
    expect(l.contains('一页画一只动物'), isFalse);
    expect(l.contains('I like the panda.'), isFalse);
    expect(l.contains('This is my book. This is a monkey.'), isTrue);
  });

  test('S6 lion 快、小鱼小；阅读页与卡片不含 mouse / I see a', () {
    final q = read('assets/data/pep/question_bank/unit3_choose.json');
    expect(q.contains('小老鼠'), isFalse);
    expect(q.contains('小鱼很小'), isTrue);
    expect(q.contains('狮子跑得很快'), isTrue);
    expect(read('assets/data/pep/cards/unit3.json').contains('The tiger is fast.'), isFalse);
    final r = read('assets/learn/pep/reading_time.json');
    expect(r.contains('I see a fast tiger.'), isFalse);
    expect(r.contains("It's a panda. It's cute."), isTrue);
  });
}
