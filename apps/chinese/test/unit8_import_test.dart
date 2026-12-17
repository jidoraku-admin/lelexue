import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/domain/unit_data.dart';
import 'package:lelexue_chinese/domain/word_chain_rule.dart';
import 'package:lelexue_chinese/domain/word_chain_session.dart';
import 'package:shared/question/question_validator.dart';

/// CH-38：第 8 单元数据导入核对（不改代码，0025 第 2 条）。
void main() {
  const pairs = {
    'assets/tongbian/g3a/chinese-unit8.json':
        '../../docs/data/chinese-unit8.json',
    'assets/tongbian/g3a/chinese-unit8-wordchain-items.json':
        '../../docs/data/chinese-g3a-unit8-wordchain-items.json',
  };

  test('资源与 docs/data 同源（逐字节一致）', () {
    pairs.forEach((asset, doc) {
      expect(
        File(asset).readAsStringSync(),
        File(doc).readAsStringSync(),
        reason: asset,
      );
    });
  });

  // 第 8 单元生字（依原书页面核对），按课次归属。
  final chars = jsonDecode(
    File('../../docs/data/chinese-g3a-unit-chars.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final lessonChars = <int, Set<String>>{};
  for (final u in (chars['units'] as List).cast<Map<String, dynamic>>()) {
    if (u['unit'] != 8) continue;
    for (final l in (u['lessons'] as List).cast<Map<String, dynamic>>()) {
      lessonChars[l['lesson'] as int] = {
        ...((l['headerChars'] as List?) ?? const []).cast<String>(),
        ...((l['writeGrid'] as List?) ?? const []).cast<String>(),
      };
    }
  }
  Set<String> all() => lessonChars.values.expand((s) => s).toSet();

  final raw = jsonDecode(
    File('assets/tongbian/g3a/chinese-unit8.json').readAsStringSync(),
  ) as Map<String, dynamic>;

  test('第 8 单元数据可被第一单元的解析器读取，单元编号为 7', () {
    final d = ChineseUnitData.fromJson(raw);
    expect(d.unit, 8);
    expect(lessonChars.keys, containsAll([23, 24, 25, 26]));
    expect(d.matchPairs.length, greaterThanOrEqualTo(6));
    expect(d.sentenceFills.length, greaterThanOrEqualTo(6));
    expect(d.transferFills.length, greaterThanOrEqualTo(6));
    expect(d.reading.questions, isNotEmpty);
  });

  test('配对、偏旁题的字都是所标课次的生字，id 不重复', () {
    final groups = [
      (raw['stepA_match'] as Map)['pairs'] as List,
      [
        (raw['stepB_cardplay'] as Map)['start'],
        ...((raw['stepB_cardplay'] as Map)['hand'] as List),
      ],
      (raw['stepC_falling'] as Map)['targets'] as List,
      (raw['stepC_falling'] as Map)['distractors'] as List,
    ];
    for (final g in groups) {
      for (final m in g.cast<Map<String, dynamic>>()) {
        expect(
          lessonChars[m['lesson']],
          contains(m['char']),
          reason: m['id'] as String,
        );
      }
      final ids = g.map((m) => (m as Map)['id']).toList();
      expect(ids.toSet().length, ids.length);
    }
  });

  test('选词题：答案在选项内，选项不重复，空缺词含本单元生字', () {
    for (final block in ['stepSentenceFill', 'stepTransfer']) {
      for (final q
          in ((raw[block] as Map)['questions'] as List)
              .cast<Map<String, dynamic>>()) {
        final opts = (q['options'] as List).cast<String>();
        expect(opts.toSet().length, opts.length, reason: q['id'] as String);
        final ans = opts[q['answerIndex'] as int];
        expect(
          ans.split('').any(all().contains),
          isTrue,
          reason: q['id'] as String,
        );
        expect(opts.where((o) => o == ans).length, 1);
      }
    }
  });

  test('接龙题通过契约 v1 校验，答案与 canLink 一致，接龙字为所标课次生字', () {
    final data = jsonDecode(
      File('assets/tongbian/g3a/chinese-unit8-wordchain-items.json')
          .readAsStringSync(),
    ) as Map<String, dynamic>;
    final items = (data['items'] as List).cast<Map<String, dynamic>>();
    expect(items, isNotEmpty);
    expect(parseWordChainRounds(data), hasLength(items.length));
    for (final q in items) {
      final id = q['id'] as String;
      expect(
        validateQuestion(q, registry: const {'chinese.word_chain': 'multi'}),
        isEmpty,
        reason: id,
      );
      final p = (q['params'] as Map)['chain'] as Map<String, dynamic>;
      final words = [
        for (final o in q['options'] as List) (o as Map)['text'] as String,
      ];
      final keys = (p['keys'] as List).cast<String>();
      final start = WordCard(
        id: 's',
        word: p['startWord'] as String,
        key: p['startKey'] as String,
      );
      final playable = [
        for (var i = 0; i < words.length; i++)
          if (canLink(start, WordCard(id: 'c$i', word: words[i], key: keys[i])))
            i,
      ];
      expect((q['answer'] as Map)['indexes'], playable, reason: id);
      expect(playable.length, lessThan(words.length), reason: id);
      expect(
        lessonChars[(q['params'] as Map)['lesson']],
        contains(p['startKey']),
        reason: id,
      );
    }
  });
}
