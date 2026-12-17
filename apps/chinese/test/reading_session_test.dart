import 'volume_paths.dart';

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/domain/reading_session.dart';

ReadingData loadReading() => ReadingData.fromJson(
  (jsonDecode(File('$testVolumeDir/chinese-unit1.json').readAsStringSync())
          as Map<String, dynamic>)['stepD_reading']
      as Map<String, dynamic>,
);

void main() {
  test('阅读题数据可解析，题目数与选项合法', () {
    final data = loadReading();
    expect(data.passage, isNotEmpty);
    expect(data.questions, isNotEmpty);
    for (final q in data.questions) {
      expect(q.options.length, greaterThanOrEqualTo(2));
      expect(q.answerIndex, inInclusiveRange(0, q.options.length - 1));
    }
  });

  test('答错可重选，答对进入下一题，全部答完后不再变化', () {
    final data = loadReading();
    final session = ReadingSession(data);
    expect(session.solvedCount, 0);

    final first = session.current!;
    final wrong = (first.answerIndex + 1) % first.options.length;
    expect(session.pick(wrong), ReadingOutcome.wrong);
    expect(session.current!.id, first.id);

    expect(session.pick(first.answerIndex), ReadingOutcome.correct);
    expect(session.solvedCount, 1);

    for (var i = session.solvedCount; i < session.total; i++) {
      session.pick(session.current!.answerIndex);
    }
    expect(session.isComplete, isTrue);
    expect(session.current, isNull);
    expect(session.pick(0), ReadingOutcome.wrong);
    expect(session.solvedCount, session.total);
  });

  test('答案下标越界时解析失败', () {
    expect(
      () => ReadingData.fromJson({
        'passage': 'x',
        'questions': [
          {
            'id': 'a',
            'question': 'q',
            'options': ['1', '2'],
            'answerIndex': 2,
          },
        ],
      }),
      throwsFormatException,
    );
  });
}
