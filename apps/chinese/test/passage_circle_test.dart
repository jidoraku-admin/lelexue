// CH-86 要求页 05：短文圈句测试（句子切分、session 判定、页面、回退路径）。

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/domain/passage_sentences.dart';
import 'package:lelexue_chinese/domain/reading_session.dart';
import 'package:lelexue_chinese/domain/unit_data.dart';
import 'package:lelexue_chinese/ui/passage_circle_page.dart';
import 'package:lelexue_chinese/ui/reading_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/game_kit/game_kit.dart';

import 'volume_paths.dart';

ReadingData _circleData() => ReadingData.fromJson({
  'passage': '春天来了。小草绿了！你看到花了吗？花开了。',
  'questions': [
    {
      'id': 'q1',
      'question': '什么变绿了？',
      'options': ['小草', '花'],
      'answerIndex': 0,
      'answerSentence': 1,
    },
    {
      'id': 'q2',
      'question': '什么开了？',
      'options': ['小草', '花'],
      'answerIndex': 1,
      'answerSentence': 3,
    },
  ],
});

void _big(WidgetTester t) {
  t.view.physicalSize = const Size(800, 3000);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
}

void main() {
  test('splitSentences：保留标点，按 。！？ 切分', () {
    expect(splitSentences('春天来了。小草绿了！你看到花了吗？'), [
      '春天来了。',
      '小草绿了！',
      '你看到花了吗？',
    ]);
  });

  test('splitSentences：引号内标点不切，省略号不切，无结尾标点保留尾句', () {
    expect(splitSentences('他说：“真好！”我们走了。'), ['他说：“真好！”', '我们走了。']);
    expect(splitSentences('他说：“你好。我来了。”然后走了。'), [
      '他说：“你好。我来了。”',
      '然后走了。',
    ]);
    expect(splitSentences('等一等……再走。'), ['等一等……再走。']);
    expect(splitSentences('没有句号'), ['没有句号']);
    expect(splitSentences(''), isEmpty);
  });

  test('ReadingSession.circle：圈对进下一题，圈错可无限重圈', () {
    final s = ReadingSession(_circleData());
    expect(s.circle(0), ReadingOutcome.wrong);
    expect(s.circle(2), ReadingOutcome.wrong);
    expect(s.wrongPending, isFalse);
    expect(s.circle(1), ReadingOutcome.correct);
    expect(s.current!.id, 'q2');
    expect(s.circle(3), ReadingOutcome.correct);
    expect(s.isComplete, isTrue);
  });

  test('answerSentence 可选；非法值抛 FormatException', () {
    expect(_circleData().supportsCircle, isTrue);
    expect(
      () => ReadingData.fromJson({
        'passage': 'a。',
        'questions': [
          {
            'id': 'x',
            'question': 'q',
            'options': ['a', 'b'],
            'answerIndex': 0,
            'answerSentence': -1,
          },
        ],
      }),
      throwsFormatException,
    );
  });

  for (final n in [1, 2]) {
    test('unit$n 现有阅读数据：无 answerSentence 时回退选择题页面', () {
      final data = ChineseUnitData.fromJson(
        jsonDecode(File('$testVolumeDir/chinese-unit$n.json').readAsStringSync())
            as Map<String, dynamic>,
      );
      if (data.reading.supportsCircle) return;
      final w = buildReadingPage(data: data.reading, onAnswer: (_) {});
      expect(w, isA<ReadingPage>());
    });
  }

  testWidgets('圈错提示再读读问题，圈对高亮，全部圈对出结算', (tester) async {
    _big(tester);
    final got = <GameAnswer>[];
    var completed = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: buildReadingPage(
          data: _circleData(),
          onAnswer: got.add,
          onComplete: () => completed++,
        ),
      ),
    );
    expect(find.byType(PassageCirclePage), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('sentence-0')));
    await tester.pump();
    expect(find.text('再读读问题，再圈一次'), findsOneWidget);
    expect(got.last.correct, isFalse);
    await tester.tap(find.byKey(const Key('feedback-continue')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('sentence-1')));
    await tester.pump();
    expect(find.byKey(const ValueKey('sentence-right')), findsOneWidget);
    expect(got.last.correct, isTrue);
    await tester.tap(find.byKey(const ValueKey('circle-next')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('sentence-3')));
    await tester.pump();
    expect(find.byKey(const ValueKey('session-result')), findsOneWidget);
    expect(completed, 1);
  });

  testWidgets('连错 2 次高亮答案句', (tester) async {
    _big(tester);
    await tester.pumpWidget(
      MaterialApp(
        home: PassageCirclePage(data: _circleData(), onAnswer: (_) {}),
      ),
    );
    for (final i in [0, 2]) {
      await tester.tap(find.byKey(ValueKey('sentence-$i')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('feedback-continue')));
      await tester.pump();
    }
    expect(find.byKey(const ValueKey('sentence-hint')), findsOneWidget);
  });
}
