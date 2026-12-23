import 'package:flutter_test/flutter_test.dart';
import 'package:shared/question/choice_shuffle.dart';

void main() {
  List<String> opts(int n) => [for (var i = 0; i < n; i++) 'opt$i'];

  test('同题稳定', () {
    final a = shuffleChoiceOptions(
        questionId: 'q1', options: opts(4), answerIndexes: [0]);
    final b = shuffleChoiceOptions(
        questionId: 'q1', options: opts(4), answerIndexes: [0]);
    expect(a.order, b.order);
    expect(a.options, b.options);
  });

  test('不同题互不相关', () {
    final orders = <String>{
      for (var i = 0; i < 50; i++)
        shuffleChoiceOptions(
                questionId: 'q$i', options: opts(4), answerIndexes: [0])
            .order
            .join(','),
    };
    expect(orders.length, greaterThan(10));
  });

  test('答案重映射正确：单选与多选，选项数 2～6', () {
    for (var n = 2; n <= 6; n++) {
      for (var q = 0; q < 30; q++) {
        final ans = n > 2 ? [0, n - 1] : [1];
        final r = shuffleChoiceOptions(
            questionId: 'x$q', options: opts(n), answerIndexes: ans);
        expect(r.options.toSet(), opts(n).toSet());
        final got = [for (final i in r.answerIndexes) r.options[i]]..sort();
        final want = [for (final i in ans) 'opt$i']..sort();
        expect(got, want);
      }
    }
  });

  test('正确答案位置大致均匀（原答案在第 1 项）', () {
    final counts = List.filled(4, 0);
    for (var q = 0; q < 2000; q++) {
      final r = shuffleChoiceOptions(
          questionId: 'id-$q', options: opts(4), answerIndexes: [0]);
      counts[r.answerIndex]++;
    }
    for (final c in counts) {
      expect(c, inInclusiveRange(400, 600));
    }
  });

  test('固定项不动', () {
    for (var q = 0; q < 50; q++) {
      final r = shuffleChoiceOptions(
          questionId: 'f$q',
          options: [...opts(3), '以上都对'],
          answerIndexes: [3],
          fixedIndexes: {3});
      expect(r.options[3], '以上都对');
      expect(r.answerIndexes, [3]);
    }
  });

  test('边界：非法输入抛错', () {
    expect(
        () => shuffleChoiceOptions(
            questionId: 'a', options: opts(1), answerIndexes: [0]),
        throwsArgumentError);
    expect(
        () => shuffleChoiceOptions(
            questionId: 'a', options: opts(7), answerIndexes: [0]),
        throwsArgumentError);
    expect(
        () => shuffleChoiceOptions(
            questionId: 'a', options: opts(4), answerIndexes: [4]),
        throwsArgumentError);
    expect(
        () => shuffleChoiceOptions(
            questionId: 'a', options: opts(4), answerIndexes: []),
        throwsArgumentError);
  });

  test('固定输入对应固定顺序（各端含 Web 一致）', () {
    const cases = {
      'q-1': [2, 0, 1, 3],
      'math-3.1.2-07': [1, 2, 0, 3],
      '语文-阅读-12': [0, 1, 3, 2],
    };
    cases.forEach((id, expected) {
      final r = shuffleChoiceOptions(
        questionId: id,
        options: opts(4),
        answerIndexes: [0],
      );
      expect(r.order, expected, reason: id);
    });
  });
}
