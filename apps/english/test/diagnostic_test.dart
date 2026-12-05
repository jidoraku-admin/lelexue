import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/diagnostic.dart';

List<DiagnosticQuestion> pool() => [
  for (var b = 0; b < 3; b++)
    for (var i = 0; i < 3; i++) DiagnosticQuestion(id: 'q$b$i', band: b),
];

void main() {
  test('梯子按难度从低到高，每档取 2 题', () {
    final ladder = buildDiagnosticLadder(pool().reversed.toList());
    expect(ladder.map((q) => q.band), [0, 0, 1, 1, 2, 2]);
  });

  test('全部答对：起点为最高档', () {
    final s = DiagnosticSession(buildDiagnosticLadder(pool()));
    while (!s.finished) {
      s.answer(correct: true, seconds: 10);
    }
    final r = s.result();
    expect(r.startBand, 2);
    expect(r.answered, 6);
    expect(r.stoppedEarly, isFalse);
  });

  test('某档答对不足一半即停止往上', () {
    final s = DiagnosticSession(buildDiagnosticLadder(pool()));
    s.answer(correct: true, seconds: 5);
    s.answer(correct: true, seconds: 5);
    s.answer(correct: false, seconds: 5);
    s.answer(correct: false, seconds: 5);
    expect(s.finished, isTrue);
    expect(s.result().startBand, 0);
    expect(s.result().answered, 4);
  });

  test('随时停下：未答完的档不计入起点', () {
    final s = DiagnosticSession(buildDiagnosticLadder(pool()));
    s.answer(correct: true, seconds: 5);
    s.answer(correct: true, seconds: 5);
    s.answer(correct: true, seconds: 5);
    s.stop();
    final r = s.result();
    expect(s.finished, isTrue);
    expect(r.startBand, 0);
    expect(r.stoppedEarly, isTrue);
  });

  test('超过约 2 分钟自动结束', () {
    final s = DiagnosticSession(buildDiagnosticLadder(pool()));
    s.answer(correct: true, seconds: 70);
    s.answer(correct: true, seconds: 60);
    expect(s.finished, isTrue);
    expect(s.result().stoppedEarly, isTrue);
  });

  test('空题库不出错，从最低档开始', () {
    final s = DiagnosticSession(const []);
    expect(s.finished, isTrue);
    expect(s.result().startBand, 0);
  });
}
