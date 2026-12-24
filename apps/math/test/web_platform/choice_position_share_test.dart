// MA-93：共通洗牌件接入后的位置占比。
// 同一文件用 `flutter test` 与 `flutter test --platform chrome` 各跑一次
// （同目录 flutter_test_config.dart 不读磁盘，Web 可加载）。
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/learn/learn_data.dart';
import 'package:lelexue_math/unit01/judge.dart';

void main() {
  test('学页检查题：四选一时答案落在各位置的占比不超过 40%，且答案重映射正确', () {
    final count = List<int>.filled(4, 0);
    const n = 400;
    for (var i = 0; i < n; i++) {
      final r = shuffleCheckOptions('位置占比题$i', ['对', 'x', 'y', 'z'], 0);
      expect(r.options[r.answer], '对');
      count[r.answer]++;
    }
    for (final c in count) {
      expect(c / n, lessThanOrEqualTo(0.4));
      expect(c, greaterThan(0));
    }
  });

  test('单元题 displayOptions：答案内容保留、同题顺序确定、位置分散', () {
    final pos = <int>{};
    for (var i = 0; i < 40; i++) {
      final item = Unit01Item(
        id: 'q$i',
        game: 'g',
        prompt: '单元题$i',
        answer: '对',
        distractors: const ['x', 'y'],
      );
      final a = displayOptions(item);
      expect(a, displayOptions(item));
      expect(a.toSet(), {'对', 'x', 'y'});
      pos.add(a.indexOf('对'));
    }
    expect(pos.length, 3);
  });
}
