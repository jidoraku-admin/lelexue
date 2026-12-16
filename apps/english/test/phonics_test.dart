import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/domain/phonics.dart';
import 'package:lelexue_english/domain/read_along.dart';
import 'package:lelexue_english/ui/phonics_word_view.dart';
import 'package:lelexue_english/ui/read_along_page.dart';
import 'package:material_ui/material_ui.dart';

PhonicsTable _table() => PhonicsTable.fromJson(
  File('assets/data/phonics_u1.json').readAsStringSync(),
);

void main() {
  setUp(() => SpeechPlayer.enabled = false);

  test('第一单元每个单词（含短语里的词）都有拼读拆分，字母拼回原词', () {
    final unit = jsonDecode(
      File('assets/data/unit1.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final t = _table();
    for (final w in unit['words'] as List) {
      final en = w['en'] as String;
      final parts = t.split(en);
      expect(parts, isNotNull, reason: '缺拼读拆分：$en');
      final joined = parts!
          .map((p) => p.map((x) => x.letters).join())
          .join(' ')
          .replaceAll(RegExp(r'[^A-Za-z ]'), '');
      final plain = en.replaceAll(RegExp(r'[^A-Za-z ]'), '');
      expect(joined.toLowerCase(), plain.toLowerCase(), reason: en);
    }
  });

  test('数据文件头标 source 与 authored_by，且每个有声片段都有发音', () {
    final m = jsonDecode(
      File('assets/data/phonics_u1.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    expect(m['source'], isNotEmpty);
    expect(m['authored_by'], isNotEmpty);
    for (final e in (m['words'] as Map<String, dynamic>).entries) {
      expect((e.value as List), isNotEmpty, reason: e.key);
      expect(
        (e.value as List).any((p) => (p['p'] as String).isNotEmpty),
        isTrue,
        reason: e.key,
      );
    }
  });

  test('词表外的词返回 null', () {
    expect(_table().split('zebra'), isNull);
  });

  testWidgets('分色显示：字母组合与发音一一对应，不发音的 e 标灰', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PhonicsWordView(word: 'name', table: _table()),
        ),
      ),
    );
    final letters = tester
        .widgetList<Text>(find.byKey(const Key('phonics-letters')))
        .toList();
    final sounds = tester
        .widgetList<Text>(find.byKey(const Key('phonics-sound')))
        .map((t) => t.data)
        .toList();
    expect(letters.map((t) => t.data), ['n', 'a', 'm', 'e']);
    expect(sounds, ['/n/', '/eɪ/', '/m/', '·']);
    expect(letters[0].style!.color, isNot(letters[1].style!.color));
    expect(letters[3].style!.color, Colors.grey);
  });

  testWidgets('跟读页接入拼读拆分，录音仍只在本机、自检后丢弃', (tester) async {
    final rec = _Rec();
    await tester.pumpWidget(
      MaterialApp(
        home: ReadAlongPage(
          words: const ['hello'],
          recorder: rec,
          phonics: _table(),
        ),
      ),
    );
    expect(find.byKey(const Key('phonics-letters')), findsNWidgets(4));
    for (final k in ['record', 'stop', 'playback', 'ok']) {
      await tester.tap(find.byKey(Key('read-along-$k')));
      await tester.pump();
    }
    expect(rec.discarded, ['/tmp/p.m4a']);
    expect(find.byKey(const Key('read-along-done')), findsOneWidget);
  });
}

class _Rec implements Recorder {
  final discarded = <String>[];
  @override
  Future<MicPermission> requestPermission() async => MicPermission.granted;
  @override
  Future<void> start() async {}
  @override
  Future<String> stop() async => '/tmp/p.m4a';
  @override
  Future<void> play(String path) async {}
  @override
  Future<void> discard(String path) async => discarded.add(path);
}
