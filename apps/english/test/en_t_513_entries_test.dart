import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/lesson_play.dart';
import 'package:lelexue_english/ui/lesson_play_games.dart';

// EN-T-513 减入口：每课只留 学、练一练 + 至多 2 个合格游戏；不合格的下线；
// 下线前本课每个词、每个课本句子仍有地方练到。
Map<String, dynamic> _json(String path) =>
    jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;

/// 练一练和课页游戏用到的数据：单元里有没有这个游戏的数据（与 lesson_play_probe 同口径）。
bool _hasUnitData(String id, int unit) {
  const files = {
    'listen_place': 'listen_place',
    'shop_stall': 'shop_stall',
    'dialogue_play': 'dialogue_play',
    'sentence_tap': 'sentence_tap',
    'match_clear': 'match_clear',
  };
  final f = files[id];
  if (f == null) return true;
  final u = (_json('assets/data/pep/$f.json')['units'] as Map)['unit$unit'];
  return u is Map && u.isNotEmpty;
}

void main() {
  final src = File('assets/data/lesson_play.json').readAsStringSync();
  final lessons = parseLessonPlay(src);
  final max = parseLessonMaxGames(src);
  final stepGames = parseLessonStepGames(src);
  final byLesson = parseLessonStepGamesByLesson(src);
  final offline = parseHubOffline(src);

  /// 课页上这一课实际显示的游戏（有数据的前 [max] 个）。
  List<String> shown(int unit, int lesson) => [
    for (final id in lessons[lesson] ?? const <String>[])
      if (lessonPlayGames[id] != null && _hasUnitData(id, unit)) id,
  ].take(max).toList();

  test('每课最多 2 个游戏；列表里的游戏编号都存在', () {
    expect(max, 2);
    for (final e in lessons.entries) {
      for (final id in e.value) {
        expect(lessonPlayGames[id], isNotNull, reason: '第 ${e.key} 课 $id');
      }
    }
    for (var u = 1; u <= 6; u++) {
      for (var l = 1; l <= 3; l++) {
        expect(shown(u, l).length, lessThanOrEqualTo(2), reason: 'U$u L$l');
        expect(shown(u, l), isNotEmpty, reason: 'U$u L$l 至少留一个游戏');
      }
    }
  });

  test('已在练一练里的玩法、不合格的玩法不再单列：词卡拖拼、消除配对、对话摆演、三合一', () {
    final all = lessons.values.expand((e) => e).toSet();
    for (final id in [
      'word_drag',
      'match_clear',
      'dialogue_play',
      'triple_clear',
    ]) {
      expect(all.contains(id), isFalse, reason: id);
    }
  });

  test('游戏大厅下线的小游戏：青蛙吃虫、看图选词、翻卡配对、对话分支、跟读', () {
    expect(offline, {'青蛙吃虫', '看图选词', '翻卡配对', '对话分支', '跟读'});
  });

  test('六个单元×三课：本课每个词和每个课本句子在保留的练习里仍能练到', () {
    // 练一练里的玩法（按步骤）：认读→词卡拖拼；听选→点词成句（第 1 课按 stepGamesByLesson 改词卡拖拼）；
    // 补全对话→对话摆演；本课小测→消除配对。
    for (var u = 1; u <= 6; u++) {
      final unit = _json('assets/data/pep/unit$u.json');
      final tap =
          ((_json('assets/data/pep/sentence_tap.json')['units']
                      as Map)['unit$u']
                  as Map)['items']
              as List;
      final ulessons = unit['lessons'] as List;
      for (var l = 1; l <= 3; l++) {
        String? stage(String kind) {
          final id = byLesson[l]?[kind] ?? stepGames[kind];
          return id != null && _hasUnitData(id, u) ? id : null;
        }

        final retained = <String>{
          for (final k in ['word', 'listen', 'dialogue', 'quiz'])
            if (stage(k) != null) stage(k)!,
          ...shown(u, l),
        };
        // 词：词卡拖拼、碎片拼词、交叉填字都按「本课 + 已学课」词表出题。
        final ownWords = [
          for (final w in (ulessons[l - 1] as Map)['words'] as List)
            w as String,
        ];
        final wordGames = {'word_drag', 'fragment_word', 'crossword'};
        expect(
          retained.intersection(wordGames),
          isNotEmpty,
          reason: 'U$u L$l 没有任何练词的玩法',
        );
        expect(ownWords, isNotEmpty, reason: 'U$u L$l 词表');
        // 课本句子：点词成句里标了本课课号的句子，需要点词成句仍在保留的练习里。
        final ownSentences = [
          for (final i in tap)
            if ((i as Map)['lesson'] == l) i['en'] as String,
        ];
        if (ownSentences.isNotEmpty) {
          expect(
            retained.contains('sentence_tap'),
            isTrue,
            reason: 'U$u L$l 点词成句里的 $ownSentences 没有地方练了',
          );
        }
      }
    }
  });
}
