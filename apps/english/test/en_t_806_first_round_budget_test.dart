import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/dialogue_play_adapter.dart';
import 'package:lelexue_english/domain/match_clear_adapter.dart';
import 'package:lelexue_english/domain/sentence_tap_round.dart';
import 'package:lelexue_english/domain/unit_loader.dart';
import 'package:lelexue_english/domain/word_drag_adapter.dart';

/// EN-T-806：每课默认路径「练一练」首轮的项数（掌握审计 standard v2 的预算：每课首轮 ≤36 项）。
/// 项 ＝ 词卡拖拼 1 词 ＋ 点词成句 1 句 ＋ 对话摆演 1 步 ＋ 消除配对 1 对（逐关累加）。
/// 第 1 课 3 关（拖拼、对话、配对），第 2、3 课 4 关（再加点词成句）。
Map<String, dynamic> _json(String f) =>
    jsonDecode(File('assets/data/pep/$f').readAsStringSync())
        as Map<String, dynamic>;

void main() {
  final dialogue = _json('dialogue_play.json');
  final match = _json('match_clear.json');
  final sentence = _json('sentence_tap.json');
  final rows = <String>[];
  for (var u = 1; u <= 6; u++) {
    final unit = const UnitLoader().parse(
      File('assets/data/pep/unit$u.json').readAsStringSync(),
    );
    for (var l = 1; l <= 3; l++) {
      test('Unit $u 第 $l 课首轮不超过 36 项', () {
        final words = wordDragItemsFromUnit(unit, lesson: l).length;
        final scenes = dialogueScenesFromJson(dialogue, 'unit$u', lesson: l);
        final steps = [for (final s in scenes) s.steps.length]
            .fold(0, (a, b) => a + b);
        final levels =
            matchClearLevelsFromJson(match, 'unit$u', lesson: l) ?? [];
        final pairs = levels.fold<int>(0, (a, x) => a + x.pairs.length);
        final sent = l == 1
            ? 0
            : sentenceTapItemsFromJson(sentence, 'unit$u', lesson: l).length;
        final total = words + steps + pairs + sent;
        rows.add('U$u-$l 词$words 句$sent 对话步$steps 配对$pairs = $total');
        expect(total, lessThanOrEqualTo(36), reason: rows.last);
      });
    }
  }
  tearDownAll(() => debugPrint(rows.join('\n')));
}
