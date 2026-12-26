import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/level_run.dart';
import 'package:lelexue_english/domain/progress.dart';
import 'package:lelexue_english/domain/unit.dart';
import 'package:lelexue_english/domain/unit_loader.dart';

void main() {
  // 单元数据读 PEP；PEP 单元数据不含句型题与运用题（题目在题库），
  // 这里内联补几道，只用来测加载器的关卡结构，不依赖具体课本内容。
  String withQuestions(String path) {
    final json = jsonDecode(File(path).readAsStringSync()) as Map;
    List<Map<String, Object>> make(String prefix, int n) => [
      for (var i = 0; i < n; i++)
        {
          'id': '$prefix-$i',
          'prompt': '$prefix 题 $i',
          'options': ['甲$i', '乙$i', '丙$i', '丁$i'],
          'answer': i % 4,
          'explanation': '$prefix 解析 $i',
        },
    ];
    json['sentenceQuestions'] = make('s', 6);
    json['useQuestions'] = make('u', 5);
    return jsonEncode(json);
  }

  final unit = const UnitLoader().parse(
    withQuestions('assets/data/pep/unit1.json'),
  );
  final firstWord = unit.words.first.en;

  test('认词关每个词出一题，题目 id 不重复', () {
    final questions = unit.levels
        .where((l) => l.stage == Stage.word)
        .expand((l) => l.questions)
        .toList();
    expect(questions.length, unit.words.length);
    expect(
      questions.map((q) => q.id).toSet().length,
      questions.length,
      reason: '题目 id 不应重复',
    );
  });

  test('单词题双向出题：偶数英→中，奇数中→英', () {
    final wordQs = unit.levels
        .where((l) => l.stage == Stage.word)
        .expand((l) => l.questions)
        .toList();
    expect(wordQs.where((q) => q.id.startsWith('w-')).isNotEmpty, isTrue);
    expect(wordQs.where((q) => q.id.startsWith('wz-')).isNotEmpty, isTrue);
    for (final q in wordQs.where((q) => q.id.startsWith('wz-'))) {
      expect(q.options[q.answer], isNot(q.prompt), reason: q.id);
    }
  });

  test('干扰项不与正确释义共享词段（避免 hello 与 hi 混淆）', () {
    final wordQs = unit.levels
        .where((l) => l.stage == Stage.word)
        .expand((l) => l.questions)
        .toList();
    final target = wordQs.firstWhere((q) => q.id == 'w-$firstWord');
    final correct = target.options[target.answer];
    final tokens = correct
        .split(RegExp(r'[；;，,（）()\s]+'))
        .where((t) => t.isNotEmpty);
    for (final o in target.options.where((o) => o != correct)) {
      for (final t in tokens) {
        expect(o.contains(t), isFalse, reason: '$o 与正确释义共享「$t」');
      }
    }
  });

  test('复习关在 Boss 之后，错题优先，无错题时抽取词汇', () {
    final progress = Progress();
    final path = progress.path(unit);
    final bossIndex = path.indexWhere((l) => l.isBoss);
    expect(path[bossIndex + 1].stage, Stage.review);
    final review = path[bossIndex + 1];
    expect(review.questions, isNotEmpty);

    final missedIds = [
      unit.levels.first.questions[0].id,
      unit.levels.first.questions[1].id,
    ];
    progress.addMissed(missedIds);
    final reviewWithMissed = progress
        .path(unit)
        .firstWhere((l) => l.id == Progress.reviewId);
    // EN-T-546：错题排在最前，不足 6 题时用单元词汇补满。
    expect(
      reviewWithMissed.questions.take(missedIds.length).map((q) => q.id),
      missedIds,
    );
    expect(reviewWithMissed.questions.length, greaterThan(missedIds.length));
  });

  test('复习答对的题目从错题本移除，答错的保留', () {
    final progress = Progress(
      missed: [
        unit.levels.first.questions[0].id,
        unit.levels.first.questions[1].id,
      ],
    );
    progress.clearMissed([unit.levels.first.questions[0].id]);
    expect(progress.missed, [unit.levels.first.questions[1].id]);
  });

  test('错题本去重且有上限', () {
    final progress = Progress();
    progress.addMissed(['a', 'a', 'b']);
    expect(progress.missed, ['a', 'b']);
    progress.addMissed(List.generate(40, (i) => 'x$i'));
    expect(progress.missed.length, Progress.maxMissed);
  });

  test('关卡顺序：认词 → 句型 → 运用 → Boss', () {
    final stages = unit.levels.map((l) => l.stage).toList();
    expect(stages.last, Stage.boss);
    expect(stages.indexOf(Stage.word) < stages.indexOf(Stage.sentence), isTrue);
    expect(stages.indexOf(Stage.sentence) < stages.indexOf(Stage.use), isTrue);
  });

  test('每题选项数正确且答案下标有效', () {
    for (final level in unit.levels) {
      for (final q in level.questions) {
        expect(q.options.length, 4, reason: q.id);
        expect(q.answer, inInclusiveRange(0, 3), reason: q.id);
        expect(
          q.options.toSet().length,
          q.options.length,
          reason: '选项不应重复：${q.id}',
        );
      }
    }
  });

  test('Boss 题目均来自其他关卡', () {
    final index = unit.questionIndex;
    final boss = unit.levels.firstWhere((l) => l.isBoss);
    for (final q in boss.questions) {
      expect(index[q.id], same(q));
    }
  });

  test('答错可立即再答，首次正确才计分', () {
    final level = unit.levels.firstWhere((l) => l.stage == Stage.sentence);
    final run = LevelRun(level);
    final wrong = (run.current.answer + 1) % 4;
    expect(run.answer(wrong), isFalse);
    expect(run.feedback, run.current.explanation);
    expect(run.answer(run.current.answer), isTrue);
    expect(run.firstTryCorrect, 0, reason: '先错后对不计首次正确');
    run.next();
    expect(run.index, 1);
  });

  test('未作答正确不能进入下一题', () {
    final run = LevelRun(unit.levels.first);
    run.next();
    expect(run.index, 0);
  });

  test('通过与星级', () {
    final level = unit.levels.firstWhere((l) => l.isBoss);
    final run = LevelRun(level);
    for (var i = 0; i < level.questions.length; i++) {
      run.answer(run.current.answer);
      run.next();
    }
    expect(run.finished, isTrue);
    expect(run.stars, 3);
    expect(run.passed, isTrue);
  });

  test('Boss 失败后生成补救关，补救通过后清除', () {
    final progress = Progress();
    final boss = unit.levels.firstWhere((l) => l.isBoss);
    final path0 = progress.path(unit);
    expect(path0.any((l) => l.id == Progress.remediationId), isFalse);

    progress.remediation.addAll([boss.questions[0].id, boss.questions[1].id]);
    final path = progress.path(unit);
    final bossIndex = path.indexWhere((l) => l.isBoss);
    expect(path[bossIndex - 1].id, Progress.remediationId);
    expect(
      progress.isUnlocked(path, bossIndex),
      isFalse,
      reason: 'Boss 在补救前不可挑战',
    );

    progress.record(Progress.remediationId, 1);
    progress.remediation.clear();
    expect(
      progress.path(unit).any((l) => l.id == Progress.remediationId),
      isFalse,
    );
  });

  test('进度 JSON 往返一致', () {
    final progress = Progress()
      ..record('word-1', 2)
      ..remediation.add('w-$firstWord');
    final restored = Progress.fromJson(progress.toJson());
    expect(restored.stars, {'word-1': 2});
    expect(restored.remediation, ['w-$firstWord']);
  });

  test('关卡需前一关通过才能解锁', () {
    final progress = Progress();
    final path = progress.path(unit);
    expect(progress.isUnlocked(path, 0), isTrue);
    expect(progress.isUnlocked(path, 1), isFalse);
    progress.record(path[0].id, 1);
    expect(progress.isUnlocked(path, 1), isTrue);
  });

  group('换单元只换数据（PEP Unit 2）', () {
    final unit2 = const UnitLoader().parse(
      withQuestions('assets/data/pep/unit2.json'),
    );

    test('单元信息来自数据', () {
      expect(unit2.code, 'Unit 2');
      expect(unit2.title, isNotEmpty);
    });

    test('认词关覆盖全部词汇', () {
      final words = unit2.levels
          .where((l) => l.stage == Stage.word)
          .expand((l) => l.questions);
      expect(words.length, unit2.words.length);
    });

    test('Unit 2 已按 #5296 对照课本核对，标记为 passed', () {
      expect(unit2.isValidated, isTrue);
    });
  });
}
