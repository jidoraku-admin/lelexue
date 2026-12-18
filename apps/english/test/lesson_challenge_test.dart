import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/lesson_challenge.dart';
import 'package:lelexue_english/ui/lesson_challenge_page.dart';
import 'package:lelexue_english/ui/lesson_list_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

String _bare(String w) => w.replaceAll(RegExp(r'[,.!?]'), '');

void main() {
  test('归一化：忽略大小写、标点与空格', () {
    expect(
      normalizeChallengeAnswer("  What’s  your NAME? "),
      "what's your name",
    );
  });

  test('数据校验：Unit 1 三课各有闯关，选项合法、答案词都在词库', () {
    for (var n = 1; n <= 3; n++) {
      final c = lessonChallengeFor('Unit 1', n)!;
      expect(c.turns, isNotEmpty);
      expect(c.takeaway, isNotEmpty);
      for (var i = 0; i < c.turns.length; i++) {
        final t = c.turns[i];
        final opts = t.basicOptions(i);
        expect(opts.length, 3);
        expect(opts.where(t.matches).length, 1, reason: t.answer);
        expect(opts.toSet().length, 3);
        final bank = t.wordBank().map((w) => w.toLowerCase()).toList();
        for (final w in t.answerWords) {
          expect(bank, contains(_bare(w).toLowerCase()));
        }
        expect(t.matches(t.wordBank().join(' ')), isFalse);
        expect(t.hint, isNotEmpty);
      }
    }
    expect(lessonChallengeFor('Unit 2', 1), isNull);
  });

  test('答错只计次数不失败，两次后给答案，答对推进', () {
    final run = ChallengeRun(lessonChallengeFor('Unit 1', 1)!);
    expect(run.submit('nope'), isFalse);
    expect(run.revealAnswer, isFalse);
    expect(run.submit('nope'), isFalse);
    expect(run.revealAnswer, isTrue);
    expect(run.finished, isFalse);
    expect(run.submit("hi i'm lele"), isTrue);
    expect(run.index, 1);
    expect(run.wrongInTurn, 0);
  });

  test('错题回收小关：只回收答错过的句子，一轮，答对即通关', () {
    final c = lessonChallengeFor('Unit 1', 1)!;
    final run = ChallengeRun(c);
    expect(run.submit('x'), isFalse);
    expect(run.submit(c.turns[0].answer), isTrue);
    expect(run.recycling, isFalse);
    expect(run.submit(c.turns[1].answer), isTrue);
    expect(run.submit('y'), isFalse);
    expect(run.submit(c.turns[2].answer), isTrue);
    expect(run.recycling, isTrue);
    expect(run.total, 2);
    expect(run.missedCount, 2);
    expect(run.current, same(c.turns[0]));
    expect(run.submit('still wrong'), isFalse);
    expect(run.submit(c.turns[0].answer), isTrue);
    expect(run.submit(c.turns[2].answer), isTrue);
    expect(run.finished, isTrue);
  });

  test('全部一次答对：不进入回收小关', () {
    final c = lessonChallengeFor('Unit 1', 1)!;
    final run = ChallengeRun(c);
    for (final t in c.turns) {
      expect(run.submit(t.answer), isTrue);
    }
    expect(run.finished, isTrue);
    expect(run.recycling, isFalse);
  });

  testWidgets('页面：基础档答错提示、答对通关并回调、结束给道理', (tester) async {
    final c = lessonChallengeFor('Unit 1', 2)!;
    var done = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: LessonChallengePage(challenge: c, onComplete: () async => done++),
      ),
    );
    await tester.tap(
      find.byKey(const ValueKey<String>('option-Good evening!')),
    );
    await tester.pump();
    expect(find.byKey(const Key('challenge-retry')), findsOneWidget);
    for (final t in c.turns) {
      await tester.tap(find.byKey(ValueKey<String>('option-${t.answer}')));
      await tester.pump();
    }
    // 第 1 句答错过，主关结束后进入错题回收小关，通关灯此时还没亮。
    expect(done, 0);
    expect(find.textContaining('错题回收小关：第 1 / 1 句'), findsOneWidget);
    await tester.tap(
      find.byKey(ValueKey<String>('option-${c.turns[0].answer}')),
    );
    await tester.pump();
    expect(done, 1);
    expect(find.byKey(const Key('challenge-done')), findsOneWidget);
    expect(find.text(c.takeaway), findsOneWidget);
  });

  testWidgets('页面：标准档选词拼句、提高档自己拼整句', (tester) async {
    final c = lessonChallengeFor('Unit 1', 3)!;
    await tester.pumpWidget(
      MaterialApp(
        home: LessonChallengePage(challenge: c, onComplete: () async {}),
      ),
    );
    await tester.tap(find.text('标准'));
    await tester.pump();
    for (final w in c.turns[0].answerWords) {
      await tester.tap(find.byKey(ValueKey<String>('word-${_bare(w)}')));
      await tester.pump();
    }
    await tester.tap(find.byKey(const Key('challenge-send')));
    await tester.pump();
    expect(find.textContaining('第 2 / 3 句'), findsOneWidget);
    await tester.tap(find.text('提高'));
    await tester.pump();
    await tester.enterText(
      find.byKey(const Key('challenge-input')),
      c.turns[1].answer,
    );
    await tester.tap(find.byKey(const Key('challenge-send')));
    await tester.pump();
    expect(find.textContaining('第 3 / 3 句'), findsOneWidget);
  });

  testWidgets('课页可达：闯按钮进入闯关页', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      const MaterialApp(
        home: LessonListPage(assetPath: 'assets/data/pep/unit1.json'),
      ),
    );
    await tester.pumpAndSettle();
    final btn = find.byKey(const ValueKey<String>('challenge-1'));
    await tester.ensureVisible(btn);
    await tester.tap(btn);
    await tester.pumpAndSettle();
    expect(find.byType(LessonChallengePage), findsOneWidget);
  });
}
