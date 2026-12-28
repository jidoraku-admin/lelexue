import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/data/after_class_items.dart';
import 'package:lelexue_chinese/domain/textbook_point_adapter.dart';

import 'volume_paths.dart';

/// CH-216 防猜（全部选择题数据源）：课后题要点、语文园地/习作/口语交际、教材点专练、
/// 单元读题。不许出现凑数的荒谬选项，答案不能明显比干扰项长。
const _filler = [
  '随便猜',
  '直接跳过',
  '盲目猜',
  '凭空猜',
  '随便抄',
  '随便说',
  '不理会',
  '不用管',
  '没有用',
  '没有作用',
  '立刻忘记',
  '马上忘掉',
  '全部忘掉',
  '我不知道',
  '只回答不知道',
  '不用解释',
  '不用交流',
  '不用找',
  '不用检查',
  '不用动脑',
  '什么也发现不了',
  '假装听懂',
  '读错了也不改',
];

class _Q {
  _Q(this.id, this.options, this.answer);
  final String id;
  final List<String> options;
  final String answer;
}

Map<String, dynamic> _read(String name) =>
    jsonDecode(File('$testVolumeDir/$name').readAsStringSync())
        as Map<String, dynamic>;

List<_Q> _all() {
  final out = <_Q>[];
  void add(Map<String, dynamic> it) {
    final opts = (it['options'] as List).cast<String>();
    final ans = it['answer'] is String
        ? it['answer'] as String
        : opts[it['answerIndex'] as int];
    out.add(_Q(it['id'] as String, opts, ans));
  }

  for (final l
      in _read('chinese-g3a-after-class-items.json')['lessons'] as List) {
    for (final it in (l as Map)['items'] as List) {
      add(it as Map<String, dynamic>);
    }
  }
  for (var u = 1; u <= 8; u++) {
    for (final g in _read('chinese-garden-unit$u.json')['groups'] as List) {
      for (final it in (g as Map)['items'] as List) {
        add(it as Map<String, dynamic>);
      }
    }
  }
  for (final g
      in _read('chinese-g3a-textbook-point-items.json')['groups'] as List) {
    for (final it in (g as Map)['items'] as List) {
      final m = it as Map<String, dynamic>;
      if (m['options'] is List && m['answer'] != null) add(m);
    }
  }
  return out;
}

void main() {
  final qs = _all();

  test('三类数据源都读到了题目（课后题 157 + 园地 111 + 专练 44 以上）', () {
    expect(qs.length, greaterThanOrEqualTo(300));
  });

  test('CH-216 册内所有 json（含单元读题 answerIndex 题）都没有凑数选项', () {
    final bad = <String>[];
    for (final e in Directory(testVolumeDir).listSync()) {
      if (e is! File || !e.path.endsWith('.json')) continue;
      final s = e.readAsStringSync();
      for (final f in _filler) {
        if (s.contains('"$f') || s.contains('$f"')) {
          bad.add('${e.path.split('/').last}：$f');
        }
      }
    }
    expect(bad, isEmpty, reason: bad.join('\n'));
  });

  test('每题的答案在选项里，选项互不相同', () {
    for (final q in qs) {
      expect(q.options.contains(q.answer), isTrue, reason: q.id);
      expect(q.options.toSet().length, q.options.length, reason: q.id);
    }
  });

  test('CH-216 禁止凑数的荒谬选项（随便猜、直接跳过等）', () {
    final bad = <String>[];
    for (final q in qs) {
      for (final o in q.options) {
        for (final f in _filler) {
          if (o.contains(f)) bad.add('${q.id}：$o');
        }
      }
    }
    expect(bad, isEmpty, reason: bad.join('\n'));
  });

  test('CH-216 答案不比最长的干扰项多出 2 个字以上', () {
    final bad = <String>[];
    for (final q in qs) {
      final others = [
        for (final o in q.options)
          if (o != q.answer) o.runes.length,
      ]..sort();
      if (q.answer.runes.length > others.last + 2) bad.add(q.id);
    }
    expect(bad, isEmpty, reason: '答案明显最长：${bad.join('、')}');
  });

  test('CH-216 答案唯一最长的题不超过一半', () {
    var longest = 0;
    for (final q in qs) {
      final a = q.answer.runes.length;
      final others = [
        for (final o in q.options)
          if (o != q.answer) o.runes.length,
      ];
      if (a > others.reduce((x, y) => x > y ? x : y)) longest++;
    }
    expect(longest / qs.length, lessThan(0.5));
  });

  test('CH-216 课后题要点出题后，每课（3 题以上）答案不都在同一位置', () {
    final lessons = parseAfterClassItems(
      _read('chinese-g3a-after-class-items.json'),
    );
    for (final l in lessons) {
      if (l.group.items.length < 3) continue;
      final cfg = buildTextbookPointChoiceConfig(l.group, (_) {});
      final pos = {for (final q in cfg!.questions) q.options.indexOf(q.answer)};
      expect(pos.length, greaterThan(1), reason: '第 ${l.lesson} 课答案位置单一');
    }
  });

  test('CH-216 答案位置不是固定的首、中、末循环：各组排布不全相同', () {
    final lessons = parseAfterClassItems(
      _read('chinese-g3a-after-class-items.json'),
    );
    final patterns = <String>{};
    for (final l in lessons) {
      final cfg = buildTextbookPointChoiceConfig(l.group, (_) {});
      if (cfg == null || cfg.questions.length < 3) continue;
      patterns.add(
        [for (final q in cfg.questions.take(3)) q.options.indexOf(q.answer)]
            .join(),
      );
    }
    expect(patterns.length, greaterThan(3), reason: '前 3 题的答案位置排布：$patterns');
  });
}
