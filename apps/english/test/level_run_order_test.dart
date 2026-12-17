import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/level_run.dart';
import 'package:lelexue_english/domain/practice_group_order.dart';
import 'package:lelexue_english/domain/unit.dart';

Question q(String id, {String? picture}) => Question(
  id: id,
  prompt: id,
  options: const ['a', 'b'],
  answer: 0,
  explanation: 'x',
  picture: picture,
);

void main() {
  test('一组出题：同一题型连续不超过 3 题，不丢题', () {
    final qs = [
      for (var i = 0; i < 6; i++) q('p$i', picture: 'cat'),
      for (var i = 0; i < 3; i++) q('t$i'),
    ];
    final run = LevelRun(
      Level(
        id: 'l',
        stage: Stage.word,
        title: 't',
        questions: qs,
        passRate: 0.6,
      ),
    );
    final seen = <Question>[];
    while (seen.length < qs.length) {
      seen.add(run.current);
      run.answer(run.current.answer);
      run.next();
    }
    expect(seen.map((e) => e.id).toSet(), qs.map((e) => e.id).toSet());
    var runLen = 0;
    var best = 0;
    String? prev;
    for (final e in seen) {
      final f = e.picture != null ? 'p' : 't';
      runLen = f == prev ? runLen + 1 : 1;
      prev = f;
      if (runLen > best) best = runLen;
    }
    expect(best, lessThanOrEqualTo(maxRun));
  });
}
