// PH-IN-62：选项排布——学页、复习、boss、选择关答案位置打散，位置占比不超 50%。
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/ch04_refraction_observation.dart';
import 'package:lelexue_physics/data/choice_level.dart';
import 'package:lelexue_physics/data/option_shuffle.dart';
import 'package:lelexue_physics/data/question_bank.dart';
import 'package:lelexue_physics/learn/learn_data.dart';
import 'package:lelexue_physics/templates/exam_hall/exam_logic.dart';

void _expectSpread(String name, List<int> positions, [int minCount = 6]) {
  if (positions.length < minCount) return;
  final counts = <int, int>{};
  for (final p in positions) {
    counts[p] = (counts[p] ?? 0) + 1;
  }
  for (final e in counts.entries) {
    expect(
      e.value / positions.length,
      lessThanOrEqualTo(0.5),
      reason: '$name：第 ${e.key + 1} 项占 ${e.value}/${positions.length}',
    );
  }
}

void main() {
  const dir = 'assets/pep/g8a';

  test('shuffleOptions 确定性且答案文字不变', () {
    final a = shuffleOptions('k', ['甲', '乙', '丙', '丁'], 0);
    final b = shuffleOptions('k', ['甲', '乙', '丙', '丁'], 0);
    expect(a.options, b.options);
    expect(a.answer, b.answer);
    expect(a.options[a.answer], '甲');
    expect(a.options.toSet(), {'甲', '乙', '丙', '丁'});
    final bad = shuffleOptions('k', ['甲', '乙'], 5);
    expect(bad.options, ['甲', '乙']);
    expect(bad.answer, 5);
  });

  test('题库（复习与 boss）：各文件选择题答案位置占比不超 50%', () {
    final files = Directory('$dir/data')
        .listSync()
        .whereType<File>()
        .where((f) => RegExp(r'ch0\d-(review|boss)\.json$').hasMatch(f.path));
    expect(files, isNotEmpty);
    for (final f in files) {
      final bank = const QuestionBankLoader().parse(f.readAsStringSync());
      final pos = <int>[
        for (final it in bank.items)
          if (it.answerKind == 'choice' && it.options.length >= 3)
            it.correctIndex!,
      ];
      _expectSpread(f.path, pos);
    }
  });

  test('学页检查题：各章答案位置占比不超 50%', () {
    for (var ch = 1; ch <= 6; ch++) {
      final raw = File('$dir/learn/ch0$ch.json').readAsStringSync();
      final pos = <int>[];
      for (final l in parseLearnChapter(raw)) {
        for (final s in l.screens) {
          final c = s.check;
          if (c != null && c.options.length >= 3) pos.add(c.answer);
        }
      }
      _expectSpread('learn ch0$ch', pos);
    }
  });

  test('学页检查题：全册汇总（PH-IN-67）占比不超 50%，每章第 3 项不超 50%', () {
    final all = <int>[];
    for (var ch = 1; ch <= 6; ch++) {
      final raw = File('$dir/learn/ch0$ch.json').readAsStringSync();
      final pos = <int>[
        for (final l in parseLearnChapter(raw))
          for (final s in l.screens)
            if (s.check != null && s.check!.options.length >= 3)
              s.check!.answer,
      ];
      all.addAll(pos);
      if (pos.isNotEmpty) {
        expect(
          pos.where((p) => p == 2).length / pos.length,
          lessThanOrEqualTo(0.5),
          reason: 'learn ch0$ch 第 3 项',
        );
      }
    }
    expect(all.length, greaterThanOrEqualTo(20));
    _expectSpread('learn 全册', all);
  });

  test('shuffleOptions 指定 slot：答案落在该位置且选项不变', () {
    for (var s = 0; s < 8; s++) {
      final r = shuffleOptions('k$s', ['甲', '乙', '丙', '丁'], 1, slot: s);
      expect(r.answer, s % 4);
      expect(r.options[r.answer], '乙');
      expect(r.options.toSet(), {'甲', '乙', '丙', '丁'});
    }
  });

  test('选择关：按章汇总答案位置占比不超 50%，且解析稳定', () {
    const loader = ChoiceLevelLoader();
    final index = loader.parseIndex(
      File('$dir/data/levels.json').readAsStringSync(),
    );
    final byChapter = <String, List<int>>{};
    for (final e in index) {
      final src = File(e.asset).readAsStringSync();
      final l1 = loader.parseLevel(src);
      final l2 = loader.parseLevel(src);
      expect(
        [for (final q in l1.questions) q.correctIndex],
        [for (final q in l2.questions) q.correctIndex],
      );
      byChapter.putIfAbsent(e.id.substring(0, 4), () => []).addAll([
        for (final q in l1.questions)
          if (q.options.length >= 3) q.correctIndex,
      ]);
    }
    byChapter.forEach(_expectSpread);
  });

  test('考场题解析：答案位置占比不超 50%，且解析稳定', () {
    final raw = jsonDecode(File('$dir/data/ch01-boss.json').readAsStringSync());
    final a = parseExamQuestions(raw, 8);
    final b = parseExamQuestions(raw, 8);
    expect(
      [for (final q in a) q.correctIndex],
      [for (final q in b) q.correctIndex],
    );
    _expectSpread('exam ch01-boss', [for (final q in a) q.correctIndex]);
  });

  test('template_checks 路径（check_mapping 题库）：全部 bank 汇总答案位置占比不超 50%', () {
    final map = jsonDecode(
      File('$dir/data/check_mapping.json').readAsStringSync(),
    );
    final files = <String>{
      for (final g in map['games'] as List) (g as Map)['bankFile'] as String,
    };
    expect(files, isNotEmpty);
    final all = <int>[];
    for (final f in files) {
      final raw = jsonDecode(File('$dir/data/$f').readAsStringSync()) as Map;
      for (final q in raw['questions'] as List) {
        final o = (q as Map)['options'];
        final a = q['answer'];
        if (o is List && o.length >= 3 && a is int) {
          all.add(
            shuffleOptions('${q['id'] ?? q['prompt']}', [
              for (final x in o) x as String,
            ], a).answer,
          );
        }
      }
    }
    expect(all.length, greaterThanOrEqualTo(20));
    _expectSpread('template_checks 汇总', all);
  });

  test('按文件（PH-IN-69）：选择关/页面小题库每个文件答案位置占比不超 50%', () {
    const loader = ChoiceLevelLoader();
    var checked = 0;
    for (final f in Directory('$dir/data').listSync().whereType<File>()) {
      if (!f.path.endsWith('.json')) continue;
      final raw = jsonDecode(f.readAsStringSync());
      if (raw is! Map || raw['type'] != 'choice') continue;
      final l = loader.parseLevel(f.readAsStringSync());
      final pos = [
        for (final q in l.questions)
          if (q.options.length >= 3) q.correctIndex,
      ];
      if (pos.length < 5) continue;
      checked++;
      _expectSpread(f.path, pos, 5);
    }
    expect(checked, greaterThanOrEqualTo(7));
  });

  test('折射预测（PH-IN-69）：答案不全在第 1 项，判定仍按文字', () {
    final d = parseRefractionData(
      File('$dir/data/ch04-observation-refraction.json').readAsStringSync(),
    );
    final idx = [
      for (final p in d.predictions)
        p.options.indexOf(d.bendOption(d.bendFor(p.from, p.to))),
    ];
    expect(idx.toSet().length, greaterThan(1));
    for (var i = 0; i < d.predictions.length; i++) {
      expect(d.isPredictionCorrect(d.predictions[i], idx[i]), isTrue);
    }
  });
}
