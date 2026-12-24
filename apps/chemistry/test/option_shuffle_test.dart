import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/experiment_models.dart';
import 'package:lelexue_chemistry/content/option_shuffle.dart';
import 'package:lelexue_chemistry/content/recipe_data.dart';
import 'package:lelexue_chemistry/content/unit1_question_loader.dart';

void main() {
  test('洗牌可复现，且答案文字不变', () {
    final a = shuffleOptions('q1', ['甲', '乙', '丙', '丁'], 0);
    final b = shuffleOptions('q1', ['甲', '乙', '丙', '丁'], 0);
    expect(a.options, b.options);
    expect(a.options[a.answerIndex], '甲');
  });

  test('题库：洗牌后正确项位置占比不超 50%', () {
    final correctAt = <int>[];
    for (final f in Directory('assets').listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.json')) continue;
      final j = jsonDecode(f.readAsStringSync());
      if (j is! Map || j['questions'] is! List) continue;
      for (final q in (j['questions'] as List)) {
        if (q is! Map || q['options'] is! List || q['answerIndex'] is! int) {
          continue;
        }
        final opts = (q['options'] as List).cast<String>();
        final ai = q['answerIndex'] as int;
        final sh = shuffleOptions('${q['id']}', opts, ai);
        expect(sh.options[sh.answerIndex], opts[ai]);
        correctAt.add(sh.answerIndex);
      }
    }
    expect(correctAt.length, greaterThan(100));
    for (var p = 0; p < 4; p++) {
      final n = correctAt.where((i) => i == p).length;
      expect(n / correctAt.length, lessThanOrEqualTo(0.5), reason: '位置 $p');
    }
  });

  test('学页小检查：洗牌后正确项位置占比不超 55%', () {
    final pos = <int>[];
    for (final f in Directory('assets').listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.json')) continue;
      final j = jsonDecode(f.readAsStringSync());
      if (j is! Map || j['lessons'] is! List) continue;
      final slots = SlotBalancer((j['unit'] as int?) ?? 0);
      for (final l in (j['lessons'] as List)) {
        if (l is! Map || l['screens'] is! List) continue;
        final screens = l['screens'] as List;
        for (var k = 0; k < screens.length; k++) {
          final c = (screens[k] as Map)['check'];
          if (c is! Map || c['options'] is! List || c['answer'] is! int) {
            continue;
          }
          final opts = (c['options'] as List).cast<String>();
          final sh = placeOptions(
            '${l['lessonId']}#$k',
            opts,
            c['answer'],
            slots.next(opts.length),
          );
          pos.add(sh.answerIndex);
        }
      }
    }
    expect(pos.length, greaterThan(20));
    // 学页小检查多为 2 选项，样本仅 30 条且按单元均衡，奇数条必有一位多 1 条，故放宽到 55%。
    for (var p = 0; p < 4; p++) {
      final n = pos.where((i) => i == p).length;
      expect(n / pos.length, lessThanOrEqualTo(0.55), reason: '位置 $p');
    }
  });

  void expectBalanced(List<int> pos, double limit) {
    for (var p = 0; p < 4; p++) {
      final n = pos.where((i) => i == p).length;
      expect(n / pos.length, lessThanOrEqualTo(limit), reason: '位置 $p');
    }
  }

  /// 按文件统计正确项位置：每个文件内任一位置不超过 ceil(n/2)（2 选项时奇数条必有一位多 1 条）。
  void expectPerFile(Map<String, List<int>> byFile, {int minItems = 6}) {
    expect(byFile, isNotEmpty);
    byFile.forEach((file, pos) {
      if (pos.length < minItems) return;
      final cap = (pos.length + 1) ~/ 2;
      for (var p = 0; p < 4; p++) {
        final n = pos.where((i) => i == p).length;
        expect(
          n,
          lessThanOrEqualTo(cap),
          reason: '$file 位置 $p（$n/${pos.length}）',
        );
      }
    });
  }

  test('单元题组（sets）：按文件走加载器，正确项位置占比不超 50%（C-IN-70）', () {
    final byFile = <String, List<int>>{};
    for (final f in Directory('assets/rj/g9a/data').listSync()) {
      if (f is! File || !f.path.endsWith('_questions.json')) continue;
      final j = jsonDecode(f.readAsStringSync());
      if (j is! Map || j['sets'] is! List) continue;
      final parsed = parseUnitQuestions(f.readAsStringSync());
      byFile[f.path] = [
        for (final qs in parsed.sets.values)
          for (final q in qs) q.answerIndex,
      ];
    }
    expectPerFile(byFile);
  });

  test('实验预测与选择：按文件走加载器，正确项位置占比不超 50%（C-IN-70）', () {
    final byFile = <String, List<int>>{};
    for (final f in Directory('assets/rj/g9a/data').listSync()) {
      if (f is! File || !f.path.endsWith('_experiments.json')) continue;
      final set = parseExperimentSet(f.readAsStringSync());
      byFile['${f.path}#predictions'] = [
        for (final e in set.predictions) e.answerIndex,
      ];
      byFile['${f.path}#choices'] = [
        for (final e in set.choices) e.answerIndex,
      ];
    }
    expectPerFile(byFile, minItems: 3);
  });

  test('配方基础档：整体与逐配方正确项位置占比不超 50%（C-IN-70）', () {
    final recipes = parseRecipes(
      File('assets/rj/g9a/data/recipes.json').readAsStringSync(),
    );
    final all = <int>[];
    final byRecipe = <String, List<int>>{};
    for (final r in recipes) {
      for (var i = 0; i < r.steps.length; i++) {
        final s = r.steps[i];
        // 与 recipe_page.dart 的 _options 同一做法：按步骤序号轮转正确项位置。
        final opts = [...s.wrongs, s.correct];
        final sh = placeOptions(s.id, opts, opts.length - 1, i);
        expect(sh.options[sh.answerIndex], s.correct);
        all.add(sh.answerIndex);
        byRecipe.putIfAbsent(r.lessonShortId, () => []).add(sh.answerIndex);
      }
    }
    expectBalanced(all, 0.5);
    expectPerFile(byRecipe, minItems: 3);
  });
}
