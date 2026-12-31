import 'package:shared/widgets/widgets.dart' show Mascot;

import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/domain/dictation.dart';
import 'package:lelexue_english/ui/dictation_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

Map<String, dynamic> _unit() =>
    jsonDecode(File('assets/data/pep/unit1.json').readAsStringSync())
        as Map<String, dynamic>;
Set<String> _audio() => (jsonDecode(
  File('assets/audio/audio_index.json').readAsStringSync(),
) as Map<String, dynamic>).keys.toSet();

void main() {
  setUp(() {
    SpeechPlayer.enabled = false;
    SharedPreferences.setMockInitialValues({});
  });

  test('池子：词与短句都有音频键，模板句不入组', () {
    final pool = buildDictationPool(_unit(), _audio());
    expect(pool.where((e) => e.isWord).length, 15);
    expect(pool.where((e) => !e.isWord), isNotEmpty);
    for (final e in pool) {
      expect(_audio(), contains(e.text));
      expect(e.text, isNot(contains('/')));
      expect(e.text, isNot(contains('___')));
    }
  });

  test('无音频的条目不入组', () {
    final pool = buildDictationPool(_unit(), {'name'});
    expect(pool.map((e) => e.text), ['name']);
  });

  test('一组 5 个、不重复、词与短句交替', () {
    final pool = buildDictationPool(_unit(), _audio());
    for (var seed = 0; seed < 20; seed++) {
      final set = pickDictationSet(pool, random: Random(seed));
      expect(set.length, 5);
      expect({for (final e in set) e.text}.length, 5);
      for (var i = 2; i < set.length; i++) {
        expect(
          set[i].isWord == set[i - 1].isWord &&
              set[i].isWord == set[i - 2].isWord,
          isFalse,
        );
      }
    }
  });

  test('答错过的词优先入组', () {
    final pool = buildDictationPool(_unit(), _audio());
    final set = pickDictationSet(
      pool,
      preferred: {'share', 'help'},
      random: Random(1),
    );
    expect(set.map((e) => e.text), containsAll(['share', 'help']));
  });

  test('再练一次放到末尾，最多再出现一次', () {
    final pool = buildDictationPool(_unit(), _audio());
    final s = DictationSession(pickDictationSet(pool, random: Random(2)));
    final first = s.current!.text;
    s.next(retry: true);
    expect(s.queue.length, 6);
    for (var i = 0; i < 4; i++) {
      s.next(retry: false);
    }
    expect(s.current!.text, first);
    s.next(retry: true); // 第二次出现，放行
    expect(s.done, isTrue);
    expect(s.queue.length, 6);
  });

  testWidgets('翻卡前不显示答案；无计时分数字样；退出重进回到同一题；结束显示数量', (t) async {
    await t.runAsync(() async {
      await t.pumpWidget(
        const MaterialApp(home: DictationPage(unitCode: 'Unit 1')),
      );
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await t.pump();
    expect(find.byKey(const Key('dictation-card')), findsNothing);
    expect(find.textContaining('分'), findsNothing);
    expect(find.textContaining('秒'), findsNothing);
    expect(find.textContaining('排行'), findsNothing);
    // 没听满两遍不能翻卡（S-76-a）；进题自动播了一遍，再点一次「再听一遍」。
    expect(find.byKey(const Key('dictation-listen-more')), findsOneWidget);
    await t.tap(find.byKey(const Key('dictation-replay')));
    await t.pump();
    expect(find.byKey(const Key('dictation-listen-more')), findsNothing);
    await t.tap(find.byKey(const Key('dictation-flip')));
    await t.pump();
    expect(find.byKey(const Key('dictation-card')), findsOneWidget);
    await t.tap(find.byKey(const Key('dictation-right')));
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await t.pump();

    // 退出重进：接着第 2 题
    await t.pumpWidget(const SizedBox());
    await t.runAsync(() async {
      await t.pumpWidget(
        const MaterialApp(home: DictationPage(unitCode: 'Unit 1')),
      );
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await t.pump();
    final prefs = await SharedPreferences.getInstance();
    final saved = jsonDecode(
      prefs.getString('english.unit1.dictation')!,
    ) as Map<String, dynamic>;
    expect(saved['position'], 1);

    for (var i = 0; i < 4; i++) {
      await t.tap(find.byKey(const Key('dictation-replay')));
      await t.pump();
      await t.tap(find.byKey(const Key('dictation-flip')));
      await t.pump();
      await t.tap(find.byKey(const Key('dictation-right')));
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await t.pump();
    }
    expect(find.byKey(const Key('dictation-done')), findsOneWidget);
    expect(find.byType(Mascot), findsOneWidget, reason: '没有乐乐');
    expect(find.byIcon(Icons.star_rounded), findsWidgets);
    expect(find.text('回到课'), findsOneWidget);
    expect(find.text('这一局学到了什么'), findsOneWidget);
    expect(find.textContaining('一组'), findsOneWidget);
    expect(prefs.getString('english.unit1.dictation'), isNull);
  });

  test('首次写对个数：再练一次的不算', () {
    final pool = buildDictationPool(_unit(), _audio());
    final s = DictationSession(pickDictationSet(pool, random: Random(3)));
    expect(s.firstTryCorrect, 5);
    s.next(retry: true);
    s.next(retry: false);
    expect(s.firstTryCorrect, 4);
  });
}
