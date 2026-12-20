import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/dictation_store.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/domain/dictation.dart';
import 'package:lelexue_english/ui/dictation_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _path = 'assets/data/pep/unit1.json';

void main() {
  setUp(() => SpeechPlayer.enabled = false);

  test('短句只取完整可听写的（无模板、不超过 4 个词）', () {
    expect(dictatableSentence('Hello! / Hi!'), isFalse);
    expect(dictatableSentence("I'm ___."), isFalse);
    expect(dictatableSentence('Nice to meet you, too.'), isFalse);
    expect(dictatableSentence('Nice to meet you.'), isTrue);
    expect(dictatableSentence("What's your name?"), isTrue);
  });

  test('一组 5 个、不重复、词与短句交替、无音频的不入组', () {
    final pool = [
      for (final w in ['hello', 'hi', 'bye', 'smile', 'help'])
        DictationItem(w, '中', isSentence: false),
      const DictationItem('Nice to meet you.', '', isSentence: true),
      const DictationItem("What's your name?", '', isSentence: true),
      const DictationItem('silent', '', isSentence: false),
    ];
    final g = buildDictationGroup(
      pool,
      hasAudio: (e) => e != 'silent',
      random: Random(1),
    );
    expect(g.length, 5);
    expect(g.map((e) => e.en).toSet().length, 5);
    expect(g.any((e) => e.en == 'silent'), isFalse);
    expect(g.map((e) => e.isSentence), [false, true, false, true, false]);
  });

  test('再练一次的词放到组末，最多再出现一次', () {
    final s = DictationSession(['a', 'b', 'c']);
    s.markAgain();
    expect(s.queue, ['a', 'b', 'c', 'a']);
    s.markRight();
    s.markRight();
    expect(s.current, 'a');
    s.markAgain();
    expect(s.queue.length, 4);
    expect(s.done, isTrue);
    expect(s.groupSize, 3);
    final back = DictationSession.fromJson(s.toJson());
    expect(back.queue, s.queue);
    expect(back.pos, s.pos);
  });

  testWidgets('翻卡前不显示答案；退出重进回到同一题；完成显示收获不显示分数', (tester) async {
    SharedPreferences.setMockInitialValues({});
    Future<void> open() async {
      await tester.pumpWidget(
        const MaterialApp(
          home: DictationPage(assetPath: _path, unitCode: 'Unit 1'),
        ),
      );
      await tester.pumpAndSettle();
    }

    await open();
    expect(
      find.byKey(const ValueKey<String>('dictation-answer')),
      findsNothing,
    );
    await tester.tap(find.byKey(const ValueKey<String>('dictation-flip')));
    await tester.pump();
    expect(
      find.byKey(const ValueKey<String>('dictation-answer')),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const ValueKey<String>('dictation-right')));
    await tester.pumpAndSettle();
    expect(find.text('第 2 个'), findsOneWidget);

    // 退出重进：回到第 2 题。
    await tester.pumpWidget(const SizedBox());
    await open();
    expect(find.text('第 2 个'), findsOneWidget);
    for (final w in ['计时', '分数', '排行', '得分']) {
      expect(find.textContaining(w), findsNothing);
    }

    // 第 2 题选「再练一次」，其余答对；共 6 次作答后结束。
    for (var i = 0; i < 5; i++) {
      await tester.tap(find.byKey(const ValueKey<String>('dictation-flip')));
      await tester.pump();
      final again = i == 0;
      await tester.tap(
        find.byKey(
          ValueKey<String>(again ? 'dictation-again' : 'dictation-right'),
        ),
      );
      await tester.pumpAndSettle();
    }
    expect(
      find.byKey(const ValueKey<String>('dictation-summary')),
      findsOneWidget,
    );
    expect(find.text('今天写了 5 个'), findsOneWidget);
    expect(await const DictationStore(unitCode: 'Unit 1').completedCount(), 1);
    expect(await const DictationStore(unitCode: 'Unit 1').load(), isNull);
  });
}
