import 'package:lelexue_chinese/data/asset_paths.dart';

import 'volume_paths.dart';

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/domain/unit_data.dart';
import 'package:lelexue_chinese/domain/word_chain_rule.dart';
import 'package:lelexue_chinese/domain/word_chain_session.dart';
import 'package:shared/question/question_validator.dart';

/// CH-69-e：单元数据导入核对（原 unit2～unit8_import_test 合并，T4）。
/// 册目录与单元清单取自目录数据：换册只改 [volumeDir]，新增单元自动纳入。
void main() {
  const volumeDir = testVolumeDir;
  final units = [
    for (final f in Directory(volumeDir).listSync().whereType<File>())
      if (RegExp(r'chinese-unit(\d+)\.json$').firstMatch(f.path) case final m?)
        int.parse(m.group(1)!),
  ]..sort();
  // 第 1 单元由 asset_sync_test 与既有专项测试覆盖，这里核对其后的单元。
  for (final n in units.where((u) => u >= 2)) {
    group('第 $n 单元', () => _checkUnit(volumeDir, n));
  }
}

void _checkUnit(String volumeDir, int n) {
  final pairs = {
    '$volumeDir/chinese-unit$n.json': '../../docs/data/chinese-unit$n.json',
    '$volumeDir/chinese-unit$n-wordchain-items.json':
        '$testDocsDataDir/chinese-$defaultChineseVolume-unit$n-wordchain-items.json',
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

  // 本单元生字，按课次归属。
  final chars = jsonDecode(
    File('$testDocsDataDir/chinese-$defaultChineseVolume-unit-chars.json')
        .readAsStringSync(),
  ) as Map<String, dynamic>;
  final writeChars = <String, String>{
    for (final e
        in ((jsonDecode(
                  File(
                    '$testDocsDataDir/chinese-$defaultChineseVolume-write-chars.json',
                  ).readAsStringSync(),
                ) as Map<String, dynamic>)['lessons']
                as Map<String, dynamic>)
            .entries)
      e.key: (e.value as Map<String, dynamic>)['writeChars'] as String,
  };
  final lessonChars = <int, Set<String>>{};
  for (final u in (chars['units'] as List).cast<Map<String, dynamic>>()) {
    if (u['unit'] != n) continue;
    for (final l in (u['lessons'] as List).cast<Map<String, dynamic>>()) {
      lessonChars[l['lesson'] as int] = {
        ...((l['headerChars'] as List?) ?? const []).cast<String>(),
        // 识字加油站字（语文园地，CH-98）：归入该单元末课，不是课文生字。
        ...((l['gardenChars'] as List?) ?? const []).cast<String>(),
        ...((l['writeGrid'] as List?) ?? const []).cast<String>(),
        // 无 writeGrid 的课（如第 8 课）会写字取写字表归属（CH-95 write-chars）。
        ...(writeChars[l['lesson'].toString()] ?? '').split(''),
      };
    }
  }
  Set<String> all() => lessonChars.values.expand((s) => s).toSet();
  // CH-105：词语表词（按课）作答案时不要求含生字。
  final wordListByLesson = {
    for (final e
        in ((jsonDecode(
                  File(
                    '$testDocsDataDir/chinese-$defaultChineseVolume-word-list.json',
                  ).readAsStringSync(),
                ) as Map<String, dynamic>)['lessons']
                as Map<String, dynamic>)
            .entries)
      int.parse(e.key): (e.value as List).cast<String>().toSet(),
  };

  final raw = jsonDecode(
    File('$volumeDir/chinese-unit$n.json').readAsStringSync(),
  ) as Map<String, dynamic>;

  test('单元数据可被第一单元的解析器读取，单元编号一致', () {
    final d = ChineseUnitData.fromJson(raw);
    expect(d.unit, n);
    expect(lessonChars, isNotEmpty);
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
    // 课本识字加油站、园地教到的字（P56 口字旁的叼、啃、含），不在识字表和写字表里。
    const taughtOutsideTables = {
      '叼', '啃', '含', '螺', '螃', '蟹', '鲤', '鲫', '鲨', '睁', '眨', '瞪', '瞅', //
    };
    for (final g in groups) {
      for (final m in g.cast<Map<String, dynamic>>()) {
        if (taughtOutsideTables.contains(m['char'])) continue;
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
          ans.split('').any(all().contains) ||
              (wordListByLesson[q['lesson']]?.contains(ans) ?? false) ||
              // CH-110：第 21 课「读读描写声音的词语」是课后题短语，不在词语表里。
              (q['id'] as String).startsWith('sfw21_'),
          isTrue,
          reason: q['id'] as String,
        );
        // 干扰项不得同样合理：每题恰好一个含本题课次生字的选项不强求，只要求答案唯一。
        expect(opts.where((o) => o == ans).length, 1);
      }
    }
  });

  test('接龙题通过契约 v1 校验，答案与 canLink 一致，接龙字为所标课次生字', () {
    final data = jsonDecode(
      File('$volumeDir/chinese-unit$n-wordchain-items.json').readAsStringSync(),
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
      // 决定 0089：接龙字可取本课词语表内词（含课后读读记记词）的共字。
      final lesson = (q['params'] as Map)['lesson'];
      final table = wordListByLesson[lesson] ?? const <String>{};
      // 决定 0090：来源层级依次为本课生字/本课词语表 → 同单元词语表 → 本册全部词语表。
      final key = p['startKey'] as String;
      final unitTable = {
        for (final l in lessonChars.keys) ...?wordListByLesson[l],
      };
      final volTable = wordListByLesson.values.expand((s) => s).toSet();
      int hit(Set<String> t) => t.where((w) => w.contains(key)).length;
      expect(
        lessonChars[lesson]!.contains(key) ||
            hit(table) >= 2 ||
            hit(unitTable) >= 2 ||
            hit(volTable) >= 2,
        isTrue,
        reason: id,
      );
      // 全部词语须在本册词语表内（决定 0090）。
      for (final w in [p['startWord'] as String, ...words]) {
        expect(volTable, contains(w), reason: '$id $w');
      }
    }
  });
}
