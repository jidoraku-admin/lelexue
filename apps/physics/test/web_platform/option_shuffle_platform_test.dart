// PH-IN-68：共通洗牌件 shuffleChoiceOptions 在 VM 与 Web（dart2js）上序列必须一致，
// 同一题在不同端选项顺序相同。期望值取自 VM 实测；
// 同一文件用 `flutter test` 与 `flutter test --platform chrome` 各跑一次。
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/data/option_shuffle.dart';
import 'package:shared/question/choice_shuffle.dart';

void main() {
  const expected = <String, String>{
    'ph-ch01-001/3': '0,1,2',
    'ph-ch01-001/4': '2,3,0,1',
    'ph-ch01-001/5': '0,4,3,1,2',
    'ch03-melt|choice/3': '1,2,0',
    'ch03-melt|choice/4': '1,0,2,3',
    'ch03-melt|choice/5': '2,1,3,0,4',
    '声音的产生/3': '1,0,2',
    '声音的产生/4': '2,3,1,0',
    '声音的产生/5': '2,1,4,0,3',
    'q-2147483647/3': '2,0,1',
    'q-2147483647/4': '2,3,0,1',
    'q-2147483647/5': '0,1,4,2,3',
    'a/3': '0,1,2',
    'a/4': '3,0,2,1',
    'a/5': '2,4,1,3,0',
  };

  test('shuffleChoiceOptions 序列与 VM 实测一致（VM 与 Web 共用）', () {
    expected.forEach((k, v) {
      final i = k.lastIndexOf('/');
      final id = k.substring(0, i);
      final n = int.parse(k.substring(i + 1));
      final r = shuffleChoiceOptions(
        questionId: id,
        options: [for (var j = 0; j < n; j++) '$j'],
        answerIndexes: const [0],
      );
      expect(r.order.join(','), v, reason: 'id=$id n=$n');
    });
  });

  test('shuffleOptions 经共通件洗牌：序列同上，答案重映射不变', () {
    expected.forEach((k, v) {
      final i = k.lastIndexOf('/');
      final id = k.substring(0, i);
      final n = int.parse(k.substring(i + 1));
      final texts = [for (var j = 0; j < n; j++) '$j'];
      final r = shuffleOptions(id, texts, 0);
      expect(r.options.join(','), v, reason: 'id=$id n=$n');
      expect(r.options[r.answer], '0');
    });
  });

  test('位置占比（Web 与 VM 同跑）：500 道 4 选项题，各位置占比 18%～32%', () {
    final counts = List<int>.filled(4, 0);
    for (var q = 0; q < 500; q++) {
      counts[shuffleOptions('ph-q$q', ['甲', '乙', '丙', '丁'], 0).answer]++;
    }
    for (final c in counts) {
      expect(c / 500, inInclusiveRange(0.18, 0.32), reason: '$counts');
    }
  });
}
