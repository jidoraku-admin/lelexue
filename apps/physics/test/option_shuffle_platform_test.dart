// PH-IN-67：Random(seed).shuffle 的序列在 VM 与 Web（dart2js）上必须一致，
// 否则同一题在不同端选项顺序不同。期望值取自 VM 实测；
// 同一文件用 `flutter test` 与 `flutter test --platform chrome` 各跑一次。
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';

void main() {
  const expected = <String, String>{
    '29/3': '0,2,1',
    '29/4': '0,1,2,3',
    '29/5': '0,2,3,1,4',
    '12345/3': '1,2,0',
    '12345/4': '1,2,0,3',
    '12345/5': '3,0,4,2,1',
    '2147483647/3': '2,1,0',
    '2147483647/4': '3,1,0,2',
    '2147483647/5': '0,3,2,4,1',
    '987654321/3': '0,1,2',
    '987654321/4': '3,1,2,0',
    '987654321/5': '1,4,0,3,2',
    '1/3': '2,1,0',
    '1/4': '2,1,3,0',
    '1/5': '0,1,2,3,4',
    '2147483640/3': '1,0,2',
    '2147483640/4': '2,3,1,0',
    '2147483640/5': '0,1,4,2,3',
  };

  test('Random(seed).shuffle 序列与 VM 实测一致（VM 与 Web 共用）', () {
    expected.forEach((k, v) {
      final parts = k.split('/');
      final seed = int.parse(parts[0]);
      final n = int.parse(parts[1]);
      final l = List<int>.generate(n, (i) => i)..shuffle(Random(seed));
      expect(l.join(','), v, reason: 'seed=$seed n=$n');
    });
  });
}
