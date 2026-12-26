import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/dialogue_play_adapter.dart';
import 'package:lelexue_english/domain/shop_stall_adapter.dart';
import 'package:lelexue_english/domain/word_art_index.dart';
import 'package:lelexue_english/ui/dialogue_play_page.dart';

/// EN-T-500：三合一词图不再用字母占位、U5 对话干扰项合理且有颜色图提示、摆摊找零有文字提示依据。
void main() {
  Map<String, dynamic> load(String f) =>
      jsonDecode(File('assets/data/pep/$f').readAsStringSync())
          as Map<String, dynamic>;

  test('三合一用的词（match_clear 全部配对）都有自带插画，不会掉到字母占位', () {
    final d = load('match_clear.json');
    for (final u in (d['units'] as Map).values) {
      for (final p in (u as Map)['pairs'] as List) {
        final en = (p as Map)['en'] as String;
        expect(wordArtAssetFor(en), isNotNull, reason: en);
      }
    }
  });

  test('hello 与 hi 是两张不同的图', () {
    expect(
      File('assets/art/pep/words/hello.svg').readAsStringSync(),
      isNot(File('assets/art/pep/words/hi.svg').readAsStringSync()),
    );
  });

  test('U5 对话摆演：干扰项不是 Bye!/Hello!/Yes, I do. 这类驴唇不对马嘴的话', () {
    final d = load('dialogue_play.json');
    final scenes = dialogueScenesFromJson(d, 'unit5', count: 9);
    expect(scenes, isNotEmpty);
    for (final s in scenes) {
      for (final st in s.steps) {
        for (final c in st.choices.where((c) => !c.correct)) {
          expect(
            ['Bye!', 'Hello!', 'Yes, I do.'],
            isNot(contains(c.text)),
            reason: '${st.line} -> ${c.text}',
          );
        }
      }
    }
  });

  test('U5 对话摆演：问 What colour is it? 的步都带颜色图提示，且颜色与答案一致', () {
    final d = load('dialogue_play.json');
    final scenes = dialogueScenesFromJson(d, 'unit5', count: 9);
    var n = 0;
    for (final s in scenes) {
      for (final st in s.steps.where((s) => s.line == 'What colour is it?')) {
        n++;
        expect(dialogueHintSwatch(st.hintColor), isNotNull, reason: st.line);
        final right = st.choices.firstWhere((c) => c.correct).text;
        expect(right, contains(st.hintColor));
      }
    }
    expect(n, greaterThanOrEqualTo(1));
  });

  test('摆摊找零 U6：语音只用 audio_index 里有的问句', () {
    final audio = jsonDecode(
      File('assets/audio/audio_index.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final orders = shopStallOrdersFromJson(
      load('shop_stall.json'),
      'unit6',
      count: 20,
    );
    expect(orders, hasLength(8));
    for (final o in orders) {
      expect(audio.containsKey(o.audioId), isTrue, reason: o.audioId);
    }
  });

  test('颜色提示色块：认得的颜色有色，不认得返回 null', () {
    expect(dialogueHintSwatch('blue'), isA<Color>());
    expect(dialogueHintSwatch(''), isNull);
  });
}
