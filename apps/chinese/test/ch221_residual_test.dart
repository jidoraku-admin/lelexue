import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/data/textbook_point_items.dart';
import 'package:lelexue_chinese/domain/textbook_point_adapter.dart';

import 'volume_paths.dart';

/// CH-221：复验线程第五轮发现的剩余问题。
/// ①荒谬干扰项（「不用观察」「声音越小越好」等）不再出现；
/// ②每个入口（一组题）里答案唯一最长的题不超过一半；
/// ③教材点专练的选择题都有讲解；④多音字「担架」读 dān（复核词典：dān jià）。
const _absurd = [
  '只背最后一句',
  '不用写日期天气',
  '可以代替上课',
  '直接换一本书',
  '声音越小越好',
  '随时打断他',
  '错的地方不管',
  '自己不用想',
  '不用去看',
  '不用观察',
  '什么也不记',
  '不管断句',
  '不用看句子',
  '闭眼想想',
  '不必再看一看',
  '只用逗号',
  '全部不用标点',
  '天气预报',
  '作者简介',
  '边听边和同桌聊别的事',
  '只听一半',
  '没有关系的事',
  '当天别人说过的每一句闲话',
  '读快一点，等意思自己跑出来',
  '全换成同音字',
  '随便换也没区别',
  '不理解也可以',
];

Map<String, dynamic> _read(String name) =>
    jsonDecode(File('$testVolumeDir/$name').readAsStringSync())
        as Map<String, dynamic>;

/// 入口 -> 选择题列表。
Map<String, List<Map<String, dynamic>>> _entries() {
  final out = <String, List<Map<String, dynamic>>>{};
  void add(String key, dynamic it) {
    final m = it as Map<String, dynamic>;
    if (m['options'] is List && m['answer'] is String) {
      (out[key] ??= []).add(m);
    }
  }

  for (final l
      in _read('chinese-g3a-after-class-items.json')['lessons'] as List) {
    for (final it in (l as Map)['items'] as List) {
      add('课后题${l['lesson']}', it);
    }
  }
  for (var u = 1; u <= 8; u++) {
    for (final g in _read('chinese-garden-unit$u.json')['groups'] as List) {
      for (final it in (g as Map)['items'] as List) {
        add('园地$u/${g['id']}', it);
      }
    }
  }
  for (final g
      in _read('chinese-g3a-textbook-point-items.json')['groups'] as List) {
    for (final it in (g as Map)['items'] as List) {
      add('专练/${g['id']}', it);
    }
  }
  return out;
}

void main() {
  final entries = _entries();

  test('没有荒谬的凑数干扰项', () {
    final bad = <String>[];
    for (final e in entries.entries) {
      for (final it in e.value) {
        for (final o in (it['options'] as List).cast<String>()) {
          for (final a in _absurd) {
            if (o.contains(a)) bad.add('${it['id']}：$o');
          }
        }
      }
    }
    expect(bad, isEmpty, reason: bad.join('\n'));
  });

  test('每个入口（含课后题每课）里答案唯一最长的题不超过一半', () {
    final bad = <String>[];
    for (final e in entries.entries) {
      if (e.value.length < 2) continue;
      var longest = 0;
      for (final it in e.value) {
        final a = (it['answer'] as String).runes.length;
        final others = [
          for (final o in (it['options'] as List).cast<String>())
            if (o != it['answer']) o.runes.length,
        ];
        if (a > others.reduce((x, y) => x > y ? x : y)) longest++;
      }
      if (longest / e.value.length > 0.5) {
        bad.add('${e.key}：$longest/${e.value.length}');
      }
    }
    expect(bad, isEmpty, reason: bad.join('\n'));
  });

  test('教材点专练的选择题都有讲解，且不用难懂的词', () {
    final bad = <String>[];
    for (final e in entries.entries) {
      for (final it in e.value) {
        final why = it['why'];
        if (why is! String || why.isEmpty) bad.add('${it['id']}：没有讲解');
        for (final w in ['互动', '凝练', '拗口']) {
          if (why is String && why.contains(w)) bad.add('${it['id']}：$w');
          if ((it['options'] as List).any((o) => (o as String).contains(w))) {
            bad.add('${it['id']}：选项含 $w');
          }
        }
      }
    }
    expect(bad, isEmpty, reason: bad.join('\n'));
  });

  test('「担架」的「担」读 dān；课后题第 16 课属第 6 单元', () {
    for (final g
        in _read('chinese-g3a-textbook-point-items.json')['groups'] as List) {
      for (final it in (g as Map)['items'] as List) {
        if ((it as Map)['id'] == 'pb804') expect(it['answer'], 'dān');
      }
    }
    for (final l
        in _read('chinese-g3a-after-class-items.json')['lessons'] as List) {
      if ((l as Map)['lesson'] == 16) expect(l['unit'], 6);
    }
  });

  test('形近字、近义词填空题带讲解，答错不再「整句读成」', () {
    final groups = parseTextbookPointItems(
      _read('chinese-g3a-textbook-point-items.json'),
    );
    for (final id in ['similar-chars-u4', 'synonym-u8']) {
      final g = groups.firstWhere((x) => x.id == id);
      final cfg = buildTextbookPointFillConfig(g, (_) {})!;
      expect(cfg.questions, isNotEmpty);
      for (final q in cfg.questions) {
        expect(q.explain, isNotNull, reason: q.id);
      }
    }
  });
}
