import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/domain/level_run.dart';
import 'package:lelexue_english/domain/unit.dart';

// 答错讲解后，本组末尾再来一次（EN-T-244，设计 §5 A2）。
Level level() => Level(
  id: 'l1',
  stage: Stage.sentence,
  title: '测试关',
  passRate: 0.5,
  questions: [
    for (var i = 1; i <= 3; i++)
      Question(
        id: 'q$i',
        prompt: '题 $i',
        options: const ['对', '错'],
        answer: 0,
        explanation: '讲解 $i',
      ),
  ],
);

void main() {
  SpeechPlayer.enabled = false;

  test('首次答错的题在组末再出现一次，且不计分', () {
    final run = LevelRun(level());
    run.answer(1); // q1 首次答错
    expect(run.feedback, '讲解 1');
    run.answer(0);
    run.next();
    run.answer(0);
    run.next();
    run.answer(0);
    run.next();
    expect(run.finished, isFalse);
    expect(run.inRetry, isTrue);
    expect(run.current.id, 'q1');
    expect(run.totalCount, 4);
    run.answer(1); // 再来一次答错：给讲解，不计分
    expect(run.feedback, '讲解 1');
    run.answer(0);
    run.next();
    expect(run.finished, isTrue);
    expect(run.firstAnswers.length, 3);
    expect(run.missed.length, 1);
    expect(run.firstTryCorrect, 2);
    expect(run.percent, 67);
  });

  test('全对则没有再来一次', () {
    final run = LevelRun(level());
    for (var i = 0; i < 3; i++) {
      run.answer(0);
      run.next();
    }
    expect(run.finished, isTrue);
    expect(run.totalCount, 3);
  });
}
