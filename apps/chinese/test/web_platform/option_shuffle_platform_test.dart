// CH-125：语文选项洗牌经共通件 shuffleChoiceOptions，VM 与 Web（dart2js）序列一致；
// 同一文件用 `flutter test` 与 `flutter test --platform chrome` 各跑一次。
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/domain/option_shuffle.dart';
import 'package:shared/question/choice_shuffle.dart';

void main() {
  test('shuffleOptions 与共通件序列一致，答案重映射不变', () {
    for (final id in ['q1', 'u1-r1', '字音-3']) {
      for (final n in [3, 4]) {
        final texts = [for (var j = 0; j < n; j++) '$j'];
        final r = shuffleOptions(id, texts, 0);
        final s = shuffleChoiceOptions(
          questionId: id,
          options: texts,
          answerIndexes: const [0],
        );
        expect(r.options, s.options);
        expect(r.options[r.answerIndex], '0');
      }
    }
  });

  test('位置占比：500 道 4 选项题，各位置占比 18%～32%', () {
    final counts = List<int>.filled(4, 0);
    for (var i = 0; i < 500; i++) {
      final r = shuffleOptions('ch-q$i', ['对', '错一', '错二', '错三'], 0);
      expect(r.options[r.answerIndex], '对');
      counts[r.answerIndex]++;
    }
    for (final c in counts) {
      expect(c / 500, inInclusiveRange(0.18, 0.32));
    }
  });
}
