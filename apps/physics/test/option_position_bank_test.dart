// PH-IN-107：本科真题库选项位置分布。
// 把复习/boss、学页检查题、选择关、模板题库的所有 4 项选择题汇总，
// 洗牌后正确答案落在各位置的占比须在 18%～32%（共通 shuffleChoiceOptions 经 shuffleOptions 接入）。
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/data/choice_level.dart';
import 'package:lelexue_physics/data/option_shuffle.dart';
import 'package:lelexue_physics/data/question_bank.dart';
import 'package:lelexue_physics/learn/learn_data.dart';

void main() {
  const dir = 'assets/pep/g8a';

  test('全题库 4 项单选题：正确答案各位置占比 18%～32%', () {
    final pos = <int>[];
    // 复习与 boss
    for (final f in Directory('$dir/data').listSync().whereType<File>().where(
      (f) => RegExp(r'ch0\d-(review|boss)\.json$').hasMatch(f.path),
    )) {
      final bank = const QuestionBankLoader().parse(f.readAsStringSync());
      for (final it in bank.items) {
        if (it.answerKind == 'choice' && it.options.length == 4) {
          pos.add(it.correctIndex!);
        }
      }
    }
    // 学页检查题
    for (var ch = 1; ch <= 6; ch++) {
      final raw = File('$dir/learn/ch0$ch.json').readAsStringSync();
      for (final l in parseLearnChapter(raw)) {
        for (final s in l.screens) {
          if (s.check != null && s.check!.options.length == 4) {
            pos.add(s.check!.answer);
          }
        }
      }
    }
    // 选择关
    const loader = ChoiceLevelLoader();
    final index = loader.parseIndex(
      File('$dir/data/levels.json').readAsStringSync(),
    );
    for (final e in index) {
      final lv = loader.parseLevel(File(e.asset).readAsStringSync());
      for (final q in lv.questions) {
        if (q.options.length == 4) pos.add(q.correctIndex);
      }
    }
    // 模板题库
    final map = jsonDecode(
      File('$dir/data/check_mapping.json').readAsStringSync(),
    );
    final files = <String>{
      for (final g in map['games'] as List) (g as Map)['bankFile'] as String,
    };
    for (final f in files) {
      final raw = jsonDecode(File('$dir/data/$f').readAsStringSync()) as Map;
      for (final q in raw['questions'] as List) {
        final o = (q as Map)['options'];
        final a = q['answer'];
        if (o is List && o.length == 4 && a is int) {
          final opts = [for (final x in o) x as String];
          pos.add(shuffleOptions('${q['id'] ?? q['prompt']}', opts, a).answer);
        }
      }
    }
    expect(pos.length, greaterThanOrEqualTo(200));
    for (var i = 0; i < 4; i++) {
      final share = pos.where((p) => p == i).length / pos.length;
      // ignore: avoid_print
      print('位置 ${i + 1}：${(share * 100).toStringAsFixed(1)}%（共 ${pos.length} 题）');
      expect(
        share,
        inInclusiveRange(0.18, 0.32),
        reason: '第 ${i + 1} 项占比 $share',
      );
    }
  });
}
