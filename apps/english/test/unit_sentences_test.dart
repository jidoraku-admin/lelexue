import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart' show CachingAssetBundle, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/domain/sentence_blocks_adapter.dart';
import 'package:lelexue_english/domain/unit_sentences.dart';
import 'package:lelexue_english/ui/lesson_list_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => (rootBundle as CachingAssetBundle).clear());

  test('条数与 docs/data 句型表一致，且无空句', () {
    final asset = File('assets/data/pep/unit_sentences.json')
        .readAsStringSync();
    final doc = File('../../docs/data/english-pep-g3a-sentences.json')
        .readAsStringSync();
    final units = (jsonDecode(doc) as Map)['units'] as Map;
    expect(units.length, 6);
    for (final e in units.entries) {
      final got = parseUnitSentences(asset, e.key as String);
      expect(got.length, (e.value as List).length, reason: '${e.key}');
      expect(got, e.value);
      expect(got.every((s) => s.trim().isNotEmpty), isTrue);
    }
    expect(parseUnitSentences(asset, 'Unit 99'), isEmpty);
  });

  test('已学说法只说已学', () {
    expect(unitLearnedLabel(0, 3), '这个单元学了 0 / 3 课');
    expect(unitLearnedLabel(3, 3), '这个单元学了 3 / 3 课');
  });

  testWidgets('单元页：已完成 0 / 3 课，点进重点句型页并列出全部句型', (tester) async {
    tester.view.physicalSize = const Size(800, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    SpeechPlayer.enabled = false;
    await tester.pumpWidget(
      const MaterialApp(
        home: LessonListPage(assetPath: 'assets/data/pep/unit1.json'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('已完成 0 / 3 课'), findsOneWidget);
    final open = find.byKey(const ValueKey<String>('open-unit-sentences'));
    await tester.ensureVisible(open);
    await tester.tap(open);
    await tester.pumpAndSettle();
    expect(
      find.text('共 10 条，点句子或「听」听正常语速，点「慢读」听慢速；___ 处换成学过的词。'),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey<String>('sentence-0')), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('sentence-slow-0')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('sentences-go-blocks')),
      findsOneWidget,
    );
  });

  test('句型深链：「___」可匹配任意词，无相符句子返回空', () {
    final unit = {
      'sentences': ['I have a pen.', 'What is your name?', 'I like cats.'],
    };
    expect(
      sentenceBlocksItemsForPattern(
        unit,
        'I have a ___.',
      ).map((i) => i.sentence),
      ['I have a pen.'],
    );
    expect(sentenceBlocksItemsForPattern(unit, 'Bye!'), isEmpty);
  });

  testWidgets('重点句型页：每条有「拼一拼」时点进只练该句型', (tester) async {
    tester.view.physicalSize = const Size(800, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    SpeechPlayer.enabled = false;
    await tester.pumpWidget(
      const MaterialApp(
        home: LessonListPage(assetPath: 'assets/data/pep/unit1.json'),
      ),
    );
    await tester.pumpAndSettle();
    final open = find.byKey(const ValueKey<String>('open-unit-sentences'));
    await tester.ensureVisible(open);
    await tester.tap(open);
    await tester.pumpAndSettle();
    final go = find.byKey(const ValueKey<String>('sentence-blocks-2'));
    await tester.ensureVisible(go);
    await tester.pumpAndSettle();
    expect(go, findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('sentence-blocks-1')),
      findsNothing,
    );
    await tester.tap(go);
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('sentence-blocks-listen')),
      findsOneWidget,
    );
  });

  test('Unit 1～6 每条重点句型都有正常语速和慢速音频（点「听」「慢读」真能响）', () {
    final asset = File('assets/data/pep/unit_sentences.json')
        .readAsStringSync();
    final index = (jsonDecode(
      File('assets/audio/audio_index.json').readAsStringSync(),
    ) as Map).cast<String, String>();
    final units = (jsonDecode(asset) as Map);
    var n = 0;
    for (var u = 1; u <= 6; u++) {
      for (final t in parseUnitSentences(asset, 'Unit $u')) {
        n++;
        final key = speakableText(t);
        expect(index[t] ?? index[key], isNotNull, reason: 'Unit $u 听：$t');
        expect(
          index['slow|$t'] ?? index['slow|$key'],
          isNotNull,
          reason: 'Unit $u 慢读：$t',
        );
        final f = index[t] ?? index[key];
        expect(File('assets/audio/$f').existsSync(), isTrue, reason: f);
      }
    }
    expect(n, greaterThan(30));
    expect(units, isNotEmpty);
  });

  testWidgets('重点句型页：每条都有「听」按钮，点句子也会读', (tester) async {
    tester.view.physicalSize = const Size(800, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    SpeechPlayer.enabled = false;
    await tester.pumpWidget(
      const MaterialApp(
        home: LessonListPage(assetPath: 'assets/data/pep/unit1.json'),
      ),
    );
    await tester.pumpAndSettle();
    final open = find.byKey(const ValueKey<String>('open-unit-sentences'));
    await tester.ensureVisible(open);
    await tester.tap(open);
    await tester.pumpAndSettle();
    for (var i = 0; i < 10; i++) {
      await tester.ensureVisible(find.byKey(ValueKey<String>('sentence-$i')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(ValueKey<String>('sentence-listen-$i')),
        findsOneWidget,
      );
      expect(find.byKey(ValueKey<String>('sentence-tap-$i')), findsOneWidget);
    }
  });
}
