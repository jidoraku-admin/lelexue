import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// PH-IN-106：题目核对修复防回归（题干不得带内部标记「备选——」）。
void main() {
  const dir = 'assets/pep/g8a/data';
  test('ch04/ch05 review 题干不含「备选——」', () {
    for (final f in ['ch04-review.json', 'ch05-review.json']) {
      expect(File('$dir/$f').readAsStringSync().contains('备选——'), isFalse,
          reason: f);
    }
  });

  test('不得出现脱字符上标、睫状肌、去皮、凹液面、中学生质量、沙漠蜃景', () {
    final files = [
      'data/ch04-review.json',
      'data/ch05-review.json',
      'data/ch06-review.json',
      'data/bossbasket-ch06.json',
      'learn/ch04.json',
      'learn/ch06.json',
    ];
    for (final f in files) {
      final t = File('assets/pep/g8a/$f').readAsStringSync();
      for (final bad in ['×10^', '睫状肌', '去皮', '凹液面', '中学生', '沙漠里有时']) {
        expect(t.contains(bad), isFalse, reason: '$f 含 $bad');
      }
    }
  });

  test('ch04 应用关去重、ch05 解析与 ch04-l5 讲解不超出教材', () {
    expect(
        File('$dir/ch04-application.json')
            .readAsStringSync()
            .contains('每个同学都能看清黑板上的字'),
        isFalse);
    expect(File('$dir/ch05-review.json').readAsStringSync(),
        isNot(contains('被大气挡住')));
    final ex =
        File('assets/pep/g8a/explain/explain_scripts.json').readAsStringSync();
    expect(ex.contains('红光偏得最少'), isFalse);
    expect(ex.contains('红偏折最小'), isFalse);
  });

  test('ch04-application 不再问反射光线与入射光线夹角', () {
    expect(
        File('$dir/ch04-application.json')
            .readAsStringSync()
            .contains('反射光线与入射光线的夹角'),
        isFalse);
  });
}
