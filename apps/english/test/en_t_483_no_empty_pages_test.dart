import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/lesson_play_probe.dart';
import 'package:lelexue_english/domain/dialogue_play_adapter.dart';
import 'package:lelexue_english/domain/match_clear_adapter.dart';
import 'package:lelexue_english/domain/sentence_tap_round.dart';

// EN-T-483：六个单元 18 课，课页里亮着的动手玩法都有内容；没有数据的玩法按钮置灰，不进空页。
Map<String, dynamic> _json(String f) =>
    jsonDecode(File('assets/data/pep/$f.json').readAsStringSync())
        as Map<String, dynamic>;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final play = jsonDecode(
    File('assets/data/lesson_play.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final lessons = (play['lessons'] as Map).map(
    (k, v) => MapEntry(int.parse(k as String), [
      for (final g in v as List) g as String,
    ]),
  );
  final dlg = _json('dialogue_play'), tap = _json('sentence_tap');
  final clear = _json('match_clear');

  for (var u = 1; u <= 6; u++) {
    for (var n = 1; n <= 3; n++) {
      test('Unit $u 第 $n 课：对话摆演、点词成句、消除配对不是空页', () {
        final ids = lessons[n] ?? const <String>[];
        if (ids.contains('dialogue_play')) {
          expect(
            dialogueScenesFromJson(dlg, 'unit$u', lesson: n, count: 9),
            isNotEmpty,
            reason: '对话摆演 U$u L$n',
          );
        }
        expect(
          sentenceTapItemsFromJson(tap, 'unit$u', lesson: n, count: 9),
          isNotEmpty,
          reason: '点词成句 U$u L$n',
        );
        expect(
          matchClearFromJson(clear, 'unit$u', lesson: n),
          isNotNull,
          reason: '消除配对 U$u L$n',
        );
      });
    }
  }

  test('没有数据的单元：对应玩法被探测为不可用（按钮置灰），有数据的单元可用', () async {
    final ok = await unavailableLessonGames('assets/data/pep/unit4.json', [
      'dialogue_play',
      'sentence_tap',
      'match_clear',
    ]);
    expect(ok, isEmpty);
    final none = await unavailableLessonGames('assets/data/pep/unit9.json', [
      'dialogue_play',
      'sentence_tap',
      'match_clear',
    ]);
    expect(none, {'dialogue_play', 'sentence_tap', 'match_clear'});
  });

  test('第 4～6 单元对话摆演场景：每课至少一个，台词都有语音', () {
    final audio = jsonDecode(
      File('assets/audio/audio_index.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final keys = (audio['entries'] as Map?)?.keys.toSet() ?? audio.keys.toSet();
    for (var u = 4; u <= 6; u++) {
      final scenes = ((dlg['units'] as Map)['unit$u'] as Map)['scenes'] as List;
      expect({for (final s in scenes) (s as Map)['lesson']}, {1, 2, 3});
      for (final s in scenes) {
        for (final st in (s as Map)['steps'] as List) {
          expect(
            keys,
            contains((st as Map)['line']),
            reason: 'U$u ${s['title']}',
          );
        }
      }
    }
  });
}
