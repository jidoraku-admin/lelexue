// PH-IN-62：选项排布——学页、复习、boss、选择关答案位置打散，位置占比不超 50%。
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/data/choice_level.dart';
import 'package:lelexue_physics/data/option_shuffle.dart';
import 'package:lelexue_physics/data/question_bank.dart';
import 'package:lelexue_physics/learn/learn_data.dart';
import 'package:lelexue_physics/templates/exam_hall/exam_logic.dart';

void _expectSpread(String name, List<int> positions) {
  if (positions.length < 6) return;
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
}
