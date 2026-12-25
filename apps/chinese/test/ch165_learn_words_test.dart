import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// CH-165：第 19/20/23/26 课词语卡、第 15 课「朝」组词须取自课本（第二轮结论）。
void main() {
  String read(int u) =>
      File('assets/tongbian/g3a/chinese-learn-unit$u.json').readAsStringSync();

  test('学页词语卡不再出现课本没有的词', () {
    const bad = <int, List<String>>{
      6: ['议论'],
      7: ['返回', '抹去', '适宜'],
      8: ['登高', '跌倒', '皆是', '瓷碗', '水缸', '锅灶'],
    };
    bad.forEach((u, words) {
      final t = read(u);
      for (final w in words) {
        expect(t.contains('"$w"'), isFalse, reason: 'unit$u 仍含「$w」');
      }
    });
    expect(read(5).contains('"朝阳"'), isFalse);
  });

  test('第二轮结论的换词在位', () {
    expect(read(6), contains('词语卡：贸易、会议、政府、赠送'));
    expect(read(7), contains('词语卡：返景、青苔、浓抹、相宜'));
    expect(read(8), contains('词语卡：庭院、足跌、弃去、众皆'));
    expect(read(8), contains('词语卡：粗瓷大碗、搪瓷缸子、病号灶、侦察'));
  });
}
