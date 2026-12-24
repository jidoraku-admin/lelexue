import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/option_shuffle.dart';

/// C-IN-69：共通洗牌件在 Web 与 VM 上序列一致、位置占比均匀。
/// 同一文件用 `flutter test` 与 `flutter test --platform chrome` 各跑一次。
void main() {
  test('同题同序，答案重映射正确', () {
    final a = shuffleOptions('chem-fixed-1', ['甲', '乙', '丙', '丁'], 0);
    final b = shuffleOptions('chem-fixed-1', ['甲', '乙', '丙', '丁'], 0);
    expect(a.options, b.options);
    expect(a.options[a.answerIndex], '甲');
  });

  test('位置占比：400 题正确项落在四个位置各约 25%', () {
    final cnt = List<int>.filled(4, 0);
    for (var i = 0; i < 400; i++) {
      final r = shuffleOptions('q-web-$i', ['甲', '乙', '丙', '丁'], 0);
      expect(r.options[r.answerIndex], '甲');
      cnt[r.answerIndex]++;
    }
    for (final c in cnt) {
      expect(c / 400, inInclusiveRange(0.15, 0.35));
    }
  });

  test('长列表稳定洗牌：元素不丢、可复现', () {
    final src = List<String>.generate(9, (i) => 's$i');
    final a = shuffleListStable('x', src, salt: 3);
    expect(a, shuffleListStable('x', src, salt: 3));
    expect([...a]..sort(), [...src]..sort());
  });
}
