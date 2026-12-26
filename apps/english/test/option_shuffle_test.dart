import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/choose_question.dart';
import 'package:lelexue_english/domain/dialogue_play_adapter.dart';
import 'package:lelexue_english/domain/listen_choose_question.dart';
import 'package:lelexue_english/domain/dialogue_question.dart';
import 'package:lelexue_english/domain/learn_script.dart';
import 'package:lelexue_english/domain/option_shuffle.dart';
import 'package:lelexue_english/domain/passage_question.dart';
import 'package:lelexue_english/domain/pep_appendix.dart';
import 'package:lelexue_english/domain/pep_extras.dart';

void main() {
  test('同题顺序稳定且答案仍可判定', () {
    const opts = ['a', 'b', 'c', 'd'];
    final x = shuffleOptions('q1', opts, 0);
    final y = shuffleOptions('q1', opts, 0);
    expect(x.options, y.options);
    expect(x.answerIndex, y.answerIndex);
    expect(x.options[x.answerIndex], 'a');
    expect(x.options.toSet(), opts.toSet());
  });

  test('非法答案下标原样返回', () {
    final r = shuffleOptions('q', ['a', 'b'], 5);
    expect(r.options, ['a', 'b']);
  });

  test('题库各位置答案占比不超 50%', () {
    final dir = Directory('assets/data/pep/question_bank');
    final counts = <int, int>{};
    var total = 0;
    for (final f in dir.listSync().whereType<File>()) {
      final name = f.path.split('/').last;
      final src = f.readAsStringSync();
      if (name.endsWith('_choose.json')) {
        for (final q in parseChooseBank(src)) {
          counts[q.answerIndex] = (counts[q.answerIndex] ?? 0) + 1;
          total++;
          expect(q.options[q.answerIndex].isNotEmpty, isTrue);
        }
      } else if (name.endsWith('_listen_choose.json')) {
        for (final q in parseListenChooseBank(src)) {
          counts[q.answerIndex] = (counts[q.answerIndex] ?? 0) + 1;
          total++;
        }
      }
    }
    expect(total, greaterThan(100));
    for (final c in counts.values) {
      expect(c / total, lessThanOrEqualTo(0.5));
    }
  });
  test('题库整体各位置答案占比 25%～40%（EN-T-459，实测 32/32/36）', () {
    final dir = Directory('assets/data/pep/question_bank');
    final counts = <int, int>{};
    var total = 0;
    for (final f in dir.listSync().whereType<File>()) {
      final name = f.path.split('/').last;
      final src = f.readAsStringSync();
      Iterable<int> idx = const <int>[];
      if (name.endsWith('_choose.json')) {
        idx = parseChooseBank(src).map((q) => q.answerIndex);
      } else if (name.endsWith('_listen_choose.json')) {
        idx = parseListenChooseBank(src).map((q) => q.answerIndex);
      }
      for (final a in idx) {
        counts[a] = (counts[a] ?? 0) + 1;
        total++;
      }
    }
    expect(counts.length, greaterThanOrEqualTo(3));
    for (final e in counts.entries) {
      final r = e.value / total;
      expect(r, inInclusiveRange(0.25, 0.40), reason: '位置 ${e.key} 占比 $r');
    }
  });
  test('dialogue_play 各步正确回应位置占比不超 50%（EN-T-366）', () {
    final data = jsonDecode(
      File('assets/data/pep/dialogue_play.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final counts = <int, int>{};
    var total = 0;
    for (final key in (data['units'] as Map).keys) {
      final scenes = dialogueScenesFromJson(data, key as String, count: 1000);
      for (final sc in scenes) {
        for (final st in sc.steps) {
          final i = st.choices.indexWhere((c) => c.correct);
          expect(i, greaterThanOrEqualTo(0));
          counts[i] = (counts[i] ?? 0) + 1;
          total++;
        }
      }
    }
    expect(total, greaterThan(5));
    for (final c in counts.values) {
      expect(c / total, lessThanOrEqualTo(0.5), reason: '$counts');
    }
  });

  test('Reading time 各位置答案占比不超 50%（EN-T-366）', () {
    final src = File('assets/learn/pep/reading_time.json').readAsStringSync();
    final counts = <int, int>{};
    var total = 0;
    for (var u = 1; u <= 6; u++) {
      final p = parseReadingPassage(src, 'Unit $u');
      if (p == null) continue;
      for (final q in p.questions) {
        counts[q.answer] = (counts[q.answer] ?? 0) + 1;
        total++;
      }
    }
    expect(total, 12);
    for (final c in counts.values) {
      expect(c / total, lessThanOrEqualTo(0.5), reason: '$counts');
    }
  });

  void expectBalanced(List<int> answers, String name) {
    expect(answers.length, greaterThan(5), reason: name);
    final counts = <int, int>{};
    for (final a in answers) {
      counts[a] = (counts[a] ?? 0) + 1;
    }
    for (final c in counts.values) {
      expect(
        c / answers.length,
        lessThanOrEqualTo(0.5),
        reason: '$name $counts',
      );
    }
  }

  test('complete_dialogue / judge_passage 各位置答案占比不超 50%（EN-T-366）', () {
    final dir = Directory('assets/data/pep/question_bank');
    final dlg = <int>[];
    final psg = <int>[];
    for (final f in dir.listSync().whereType<File>()) {
      final name = f.path.split('/').last;
      final src = f.readAsStringSync();
      if (name.endsWith('_complete_dialogue.json')) {
        dlg.addAll(parseDialogueBank(src).map((q) => q.answerIndex));
      } else if (name.endsWith('_judge_passage.json')) {
        psg.addAll(parsePassageBank(src).map((q) => q.answerIndex));
      }
    }
    expectBalanced(dlg, 'complete_dialogue');
    expectBalanced(psg, 'judge_passage');
  });

  test('题库每个单元文件的最大答案位置占比不超 50%（EN-T-380）', () {
    final dir = Directory('assets/data/pep/question_bank');
    var checked = 0;
    for (final f in dir.listSync().whereType<File>()) {
      final name = f.path.split('/').last;
      final src = f.readAsStringSync();
      List<int> a;
      if (name.endsWith('_listen_choose.json')) {
        a = parseListenChooseBank(src).map((q) => q.answerIndex).toList();
      } else if (name.endsWith('_choose.json')) {
        a = parseChooseBank(src).map((q) => q.answerIndex).toList();
      } else if (name.endsWith('_complete_dialogue.json')) {
        a = parseDialogueBank(src).map((q) => q.answerIndex).toList();
      } else if (name.endsWith('_judge_passage.json')) {
        a = parsePassageBank(src).map((q) => q.answerIndex).toList();
      } else {
        continue;
      }
      final counts = <int, int>{};
      for (final i in a) {
        counts[i] = (counts[i] ?? 0) + 1;
      }
      for (final c in counts.values) {
        expect(c / a.length, lessThanOrEqualTo(0.5), reason: '$name $counts');
      }
      checked++;
    }
    expect(checked, 24);
  });

  test('学页检查题各位置答案占比不超 50%（EN-T-366）', () {
    final answers = <int>[];
    for (var u = 1; u <= 6; u++) {
      final f = File('assets/learn/pep/unit$u.json');
      if (!f.existsSync()) continue;
      for (final ls in parseLearnScripts(f.readAsStringSync()).values) {
        for (final sc in ls.screens) {
          if (sc.check != null) answers.add(sc.check!.answer);
        }
      }
    }
    expectBalanced(answers, 'learn_check');
  });

  test('appendix 练习题各位置答案占比不超 50%（EN-T-366）', () {
    final d = parseAppendix(
      File('assets/learn/pep/appendix.json').readAsStringSync(),
    );
    final answers = <int>[
      for (final r in d.revisions) ...r.practice.map((q) => q.answer),
      for (final r in d.songs) ...r.practice.map((q) => q.answer),
      for (final r in d.chants) ...r.practice.map((q) => q.answer),
      ...d.alphabetPractice.map((q) => q.answer),
    ];
    expectBalanced(answers, 'appendix');
  });

  test('每个单元题库文件各位置答案占比不超 50%（EN-T-380）', () {
    final dir = Directory('assets/data/pep/question_bank');
    final suffixes = <String, List<int> Function(String)>{
      '_choose.json': (s) =>
          parseChooseBank(s).map((q) => q.answerIndex).toList(),
      '_listen_choose.json': (s) =>
          parseListenChooseBank(s).map((q) => q.answerIndex).toList(),
      '_complete_dialogue.json': (s) =>
          parseDialogueBank(s).map((q) => q.answerIndex).toList(),
      '_judge_passage.json': (s) =>
          parsePassageBank(s).map((q) => q.answerIndex).toList(),
    };
    for (final f in dir.listSync().whereType<File>()) {
      final name = f.path.split('/').last;
      for (final e in suffixes.entries) {
        if (!name.endsWith(e.key)) continue;
        final answers = e.value(f.readAsStringSync());
        if (answers.length < 3) continue;
        final counts = <int, int>{};
        for (final a in answers) {
          counts[a] = (counts[a] ?? 0) + 1;
        }
        for (final c in counts.values) {
          expect(
            c / answers.length,
            lessThanOrEqualTo(0.5),
            reason: '$name $counts',
          );
        }
      }
    }
  });
}
