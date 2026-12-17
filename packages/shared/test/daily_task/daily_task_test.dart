import 'package:flutter_test/flutter_test.dart';
import 'package:shared/core/core.dart';
import 'package:shared/daily_task/daily_task.dart';

DailyTaskOffer offer({
  int n = 4,
  int m = 5,
  String key = 'k1',
  String t = '今天学 4 个单词',
}) =>
    DailyTaskOffer(
      subject: SubjectCode.english,
      title: t,
      knowledgePointCount: n,
      estimatedMinutes: m,
      taskKey: key,
    );

void main() {
  test('小学 3–5 个知识点合法，2 或 6 不合法', () {
    expect(offer(n: 3).isValidFor(Stage.primary), isTrue);
    expect(offer(n: 5).isValidFor(Stage.primary), isTrue);
    expect(offer(n: 2).isValidFor(Stage.primary), isFalse);
    expect(offer(n: 6).isValidFor(Stage.primary), isFalse);
  });

  test('初中 1–2 个知识点合法，3 不合法', () {
    expect(offer(n: 1).isValidFor(Stage.junior), isTrue);
    expect(offer(n: 2).isValidFor(Stage.junior), isTrue);
    expect(offer(n: 3).isValidFor(Stage.junior), isFalse);
  });

  test('学段为 null 时放宽到 1–5', () {
    expect(offer(n: 1).isValidFor(null), isTrue);
    expect(offer(n: 6).isValidFor(null), isFalse);
  });

  test('时长 3–6 分钟之外、taskKey 过长或为空、标题为空均不合法', () {
    expect(offer(m: 2).isValidFor(null), isFalse);
    expect(offer(m: 7).isValidFor(null), isFalse);
    expect(offer(m: 3).isValidFor(null), isTrue);
    expect(offer(key: 'a' * 33).isValidFor(null), isFalse);
    expect(offer(key: '').isValidFor(null), isFalse);
    expect(offer(t: ' ').isValidFor(null), isFalse);
  });

  test('DailyTaskResult 最多保留 3 个非空知识点名', () {
    final r = DailyTaskResult(
      subject: SubjectCode.math,
      taskKey: 'k',
      learnedNames: ['a', '', 'b', 'c', 'd'],
    );
    expect(r.learnedNames, ['a', 'b', 'c']);
  });
}
