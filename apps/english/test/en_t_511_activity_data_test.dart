import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/textbook_activity.dart';

/// EN-T-511：课本三个活动的数据校验——数量与图一致、单双数正确、
/// 动作词不进拼写/认词关/干扰项。
Map<String, dynamic> _load(String name) =>
    jsonDecode(File('assets/data/pep/$name').readAsStringSync())
        as Map<String, dynamic>;

void main() {
  final data = _load('textbook_activities.json');
  final audio = jsonDecode(
    File('assets/audio/audio_index.json').readAsStringSync(),
  ) as Map<String, dynamic>;

  List<dynamic> qs(String unit, String act) =>
      (((data['units'] as Map)[unit] as Map)[act] as Map)['questions']
          as List<dynamic>;

  test('三个活动都在对应单元有数据，题目选项含答案且不重复', () {
    for (final (unit, act) in [
      ('unit3', 'listen_do'),
      ('unit6', 'count_parts'),
      ('unit6', 'odd_even'),
    ]) {
      final list = activityQuestionsFromJson(data, unit, act, count: 99);
      expect(list, isNotEmpty, reason: '$unit $act');
      for (final q in list) {
        final ids = q.options.map((o) => o.id).toList();
        expect(ids.toSet().length, ids.length, reason: q.id);
        expect(ids, contains(q.answer), reason: q.id);
      }
    }
    expect(activityQuestionsFromJson(data, 'unit1', 'listen_do'), isEmpty);
  });

  test('数身体部位：答案 = 图上画的数量 × 组数（图和题目同一个来源）', () {
    final facts = (data['facts'] as Map).cast<String, dynamic>();
    for (final q in qs('unit6', 'count_parts')) {
      final m = (q as Map).cast<String, dynamic>();
      final who = m['who'] as String;
      final part = m['part'] as String;
      final groups = (m['groups'] as num).toInt();
      final int per;
      if (who == 'children' || who == 'things') {
        per = 1;
      } else {
        per = (activityFigureCounts[who]![part])!;
        expect((facts[who] as Map)[part], per, reason: '${m['id']} 数据表与图一致');
      }
      expect(
        int.parse(m['answer'] as String),
        per * groups,
        reason: m['id'] as String,
      );
    }
    // 课本事实：蜘蛛 8 条腿、蜜蜂 6 条腿。
    expect(activityFigureCounts['spider']!['legs'], 8);
    expect(activityFigureCounts['bee']!['legs'], 6);
    // 重点数 seven、eight、nine 都出现。
    final answers = {
      for (final q in qs('unit6', 'count_parts')) (q as Map)['answer'],
    };
    expect(answers, containsAll(['7', '8', '9']));
  });

  test('单双数：分类题答案和奇偶一致；补齐数列隔一个、缺的数在选项里', () {
    for (final q in qs('unit6', 'odd_even')) {
      final m = (q as Map).cast<String, dynamic>();
      if (m['kind'] == 'sort') {
        final n = (m['number'] as num).toInt();
        expect(m['answer'], n.isOdd ? 'odd' : 'even', reason: '$n');
      } else if (m['kind'] == 'pick') {
        final ans = int.parse(m['answer'] as String);
        final parity = m['parity'] as String;
        final opts = [
          for (final o in m['options'] as List) int.parse((o as Map)['id']),
        ];
        if (parity.startsWith('not-')) {
          // 「哪个不是 odd／even」：答案与要排除的类型相反，其余选项都是那一类。
          final excluded = parity == 'not-odd' ? 'odd' : 'even';
          expect(ans.isOdd ? 'odd' : 'even', isNot(excluded));
          expect(
            opts.where((n) => (n.isOdd ? 'odd' : 'even') == excluded).length,
            opts.length - 1,
          );
        } else {
          expect(parity, ans.isOdd ? 'odd' : 'even');
          expect(opts.where((n) => n.isOdd == ans.isOdd), [
            ans,
          ], reason: '只有一个对');
        }
      } else {
        final seq = [for (final v in (m['seq'] as List)) (v as num?)?.toInt()];
        final gap = seq.indexOf(null);
        final other = [
          for (var i = 0; i + 1 < seq.length; i++)
            if (seq[i] != null && seq[i + 1] != null) i,
        ].first;
        final step = seq[other + 1]! - seq[other]!;
        expect(step.abs(), 2, reason: '单数、双数数列隔一个');
        final ans = int.parse(m['answer'] as String);
        expect(ans, gap == 0 ? seq[1]! - step : seq[gap - 1]! + step);
        final shown = seq.whereType<int>().toSet();
        for (final o in m['options'] as List) {
          expect(shown.contains(int.parse((o as Map)['id'])), isFalse);
        }
      }
    }
    final round = activityQuestionsFromJson(data, 'unit6', 'odd_even', seed: 3);
    final sorts = round.where((q) => q.kind == 'sort').toList();
    expect(sorts.where((q) => q.answer == 'odd').length, 3);
    expect(sorts.where((q) => q.answer == 'even').length, 3);
    expect(round.where((q) => q.kind == 'pick').length, 3);
    expect(round.where((q) => q.kind == 'seq').length, 3);
    // 补数列至少两道缺口在中间，不能一眼看出两端。
    final inner = round.where((q) {
      if (q.kind != 'seq') return false;
      final sq = q.raw['seq'] as List;
      final g = sq.indexOf(null);
      return g > 0 && g < sq.length - 1;
    });
    expect(inner.length, greaterThanOrEqualTo(2));
    // 至少两道是 4 个选项：同奇偶的选项不止一个，不能只靠单双蒙对。
    expect(
      round.where((q) => q.kind == 'seq' && q.options.length >= 4).length,
      greaterThanOrEqualTo(2),
    );
    // 多个 seed 都满足
    for (var sd = 1; sd < 12; sd++) {
      final r2 = activityQuestionsFromJson(data, 'unit6', 'odd_even', seed: sd);
      expect(
        r2.where((q) => q.kind == 'seq' && q.options.length >= 4).length,
        greaterThanOrEqualTo(2),
        reason: 'seed $sd',
      );
    }
  });

  test('听做：五个动作对五个动物；选项只有动物词，动作词不当干扰项', () {
    const pairs = {
      'run': 'dog',
      'sleep': 'cat',
      'sing': 'bird',
      'hop': 'rabbit',
      'swim': 'fish',
    };
    final seen = <String>{};
    for (final q in qs('unit3', 'listen_do')) {
      final m = (q as Map).cast<String, dynamic>();
      final action = m['action'] as String;
      expect(pairs[action], m['answer']);
      expect(
        (m['prompt'] as String).toLowerCase(),
        '$action like a ${m['answer']}.',
      );
      for (final o in (m['options'] as List)) {
        expect(pairs.keys, isNot(contains(o)), reason: '动作词不当选项');
        expect(pairs.values, contains(o));
      }
      seen.add(action);
    }
    expect(seen, pairs.keys.toSet());
  });

  test('动作词不进单元词表（不考拼写、不进认词关），活动选项里也不当干扰项', () {
    const actions = {'sleep', 'sing', 'hop', 'swim'};
    final u3 = _load('unit3.json');
    final words = [
      for (final w in (u3['words'] as List)) (w as Map)['en'] as String,
    ];
    for (final a in actions) {
      expect(words, isNot(contains(a)), reason: '$a 不在单元词表（不考拼写、不进认词关）');
    }
    // 词卡拖拼、碎片拼词、找拼写错等拼写类玩法的词都取自单元词表，词表里没有动作词，就不会考拼写。
    for (final unit in ['unit1', 'unit2', 'unit3', 'unit4', 'unit5', 'unit6']) {
      final ws = [
        for (final w in (_load('$unit.json')['words'] as List))
          (w as Map)['en'] as String,
      ];
      for (final a in actions) {
        expect(ws, isNot(contains(a)), reason: '$unit 词表里不能有 $a');
      }
    }
  });

  test('活动里要读的英文都有语音（没有语音的只在清单里登记，不阻塞）', () {
    final missing = <String>[];
    for (final (unit, act) in [
      ('unit3', 'listen_do'),
      ('unit6', 'count_parts'),
      ('unit6', 'odd_even'),
    ]) {
      for (final q in activityQuestionsFromJson(data, unit, act, count: 99)) {
        if (q.prompt.isNotEmpty && !audio.containsKey(q.prompt)) {
          missing.add(q.prompt);
        }
      }
    }
    expect(missing, isEmpty, reason: '缺语音：${missing.toSet()}');
  });
}
