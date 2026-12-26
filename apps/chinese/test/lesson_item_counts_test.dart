import 'package:lelexue_chinese/data/asset_paths.dart';

import 'volume_paths.dart';

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// CH-63-b：按课补题的数据校验。
/// 设计依据 docs/product/chinese-lesson-organization.md 第 2、4 节：
/// 全册 26 课，每课每个掌握步骤不少于最少题量；题目按课次筛选，字属于所标课次。
const _minMatch = 2;
const _minRadical = 2;
const _minWordChain = 1;
const _minSentence = 2;
const _minFalling = 1;
const _minTransfer = 2;

Map<String, dynamic> _json(String p) =>
    jsonDecode(File(p).readAsStringSync()) as Map<String, dynamic>;

List<Map<String, dynamic>> _list(Object? o) =>
    (o as List).cast<Map<String, dynamic>>();

void main() {
  // 课次 -> 生字集合；单元 -> 课次列表
  final chars = _json(
    '$testDocsDataDir/chinese-$defaultChineseVolume-unit-chars.json',
  );
  final lessonChars = <int, Set<String>>{};
  final unitLessons = <int, List<int>>{};
  for (final u in _list(chars['units'])) {
    for (final l in _list(u['lessons'])) {
      final n = l['lesson'] as int;
      lessonChars[n] = {
        ...((l['headerChars'] as List?) ?? const []).cast<String>(),
        // 识字加油站字（语文园地，CH-98）：归入该单元末课，不是课文生字。
        ...((l['gardenChars'] as List?) ?? const []).cast<String>(),
        ...((l['writeGrid'] as List?) ?? const []).cast<String>(),
      };
      (unitLessons[u['unit'] as int] ??= []).add(n);
    }
  }

  // CH-127：迁移题多字答案只用词语表内的词，教材无词语表的课（第 3、4、7、9、10、13、19、26 课）不设多字词迁移题，也不要求最少迁移题量。
  final wordTable = {
    for (final e
        in (_json(
                  '$testDocsDataDir/chinese-$defaultChineseVolume-word-list.json',
                )['lessons']
                as Map<String, dynamic>)
            .entries)
      int.parse(e.key): (e.value as List).cast<String>().toSet(),
  };
  final wordTableLessons = wordTable.keys.toSet();

  final data = {
    for (var u = 1; u <= 8; u++) u: _json('$testVolumeDir/chinese-unit$u.json'),
  };
  final chains = {
    for (var u = 1; u <= 8; u++)
      u: _json('$testVolumeDir/chinese-unit$u-wordchain-items.json'),
  };

  Map<int, int> count(
    Iterable<Map<String, dynamic>> xs, [
    int Function(Map)? f,
  ]) {
    final m = <int, int>{};
    for (final x in xs) {
      final l = f != null ? f(x) : x['lesson'] as int;
      m[l] = (m[l] ?? 0) + 1;
    }
    return m;
  }

  test('全册 26 课，每课每个掌握步骤达到最少题量', () {
    expect(lessonChars.length, 26);
    for (var u = 1; u <= 8; u++) {
      final d = data[u]!;
      final cp = d['stepB_cardplay'] as Map<String, dynamic>;
      final fl = d['stepC_falling'] as Map<String, dynamic>;
      final match = count(_list((d['stepA_match'] as Map)['pairs']));
      final radical = count([
        cp['start'] as Map<String, dynamic>,
        ..._list(cp['hand']),
      ]);
      final falling = count([
        ..._list(fl['targets']),
        for (final g in _list(fl['lessonGroups'] ?? const []))
          ..._list(g['targets']),
      ]);
      final sentence = count(
        _list((d['stepSentenceFill'] as Map)['questions']),
      );
      final transfer = count(_list((d['stepTransfer'] as Map)['questions']));
      final wordchain = count(
        _list(chains[u]!['items']),
        (m) => (m['params'] as Map)['lesson'] as int,
      );
      for (final l in unitLessons[u]!) {
        expect(
          match[l] ?? 0,
          greaterThanOrEqualTo(_minMatch),
          reason: '第 $l 课字音配对',
        );
        expect(
          radical[l] ?? 0,
          greaterThanOrEqualTo(_minRadical),
          reason: '第 $l 课偏旁选字',
        );
        expect(
          wordchain[l] ?? 0,
          greaterThanOrEqualTo(_minWordChain),
          reason: '第 $l 课词语接龙',
        );
        expect(
          sentence[l] ?? 0,
          greaterThanOrEqualTo(_minSentence),
          reason: '第 $l 课句中选词',
        );
        expect(
          falling[l] ?? 0,
          greaterThanOrEqualTo(_minFalling),
          reason: '第 $l 课找字',
        );
        if (wordTableLessons.contains(l)) {
          expect(
            transfer[l] ?? 0,
            greaterThanOrEqualTo(_minTransfer),
            reason: '第 $l 课选词迁移',
          );
        }
      }
    }
  });

  test('所有带课次的字都属于所标课次，且同一组内 id 不重复', () {
    for (var u = 1; u <= 8; u++) {
      final d = data[u]!;
      final cp = d['stepB_cardplay'] as Map<String, dynamic>;
      final fl = d['stepC_falling'] as Map<String, dynamic>;
      final groups = [
        _list((d['stepA_match'] as Map)['pairs']),
        [cp['start'] as Map<String, dynamic>, ..._list(cp['hand'])],
        _list(fl['targets']),
        _list(fl['distractors']),
        for (final g in _list(fl['lessonGroups'] ?? const [])) ...[
          _list(g['targets']),
          _list(g['distractors']),
        ],
      ];
      final fallingIds = <String>[];
      for (final g in groups) {
        for (final m in g) {
          // 课本园地、识字加油站（P56 口字旁、P93 虫字旁鱼字旁、P107 目字旁）教到、不归本课字表的字。 语文园地字（B8）按词语表位置挂第 8、12 课，不在该课识字表。
          if ('叼啃含螺螃蟹鲤鲫鲨睁眨瞪瞅恒圣萌妥轴阁培厘申介绍宗旨占乏'.contains(m['char'] as String)) {
            continue;
          }
          expect(
            lessonChars[m['lesson']],
            contains(m['char']),
            reason: '第 $u 单元 ${m['id']} ${m['char']} 不属第 ${m['lesson']} 课',
          );
        }
        final ids = g.map((m) => m['id'] as String).toList();
        expect(ids.toSet().length, ids.length, reason: '第 $u 单元 id 重复');
      }
      for (final g in _list(fl['lessonGroups'] ?? const [])) {
        fallingIds.addAll([
          ..._list(g['targets']).map((m) => m['id'] as String),
          ..._list(g['distractors']).map((m) => m['id'] as String),
        ]);
      }
      fallingIds.addAll([
        ..._list(fl['targets']).map((m) => m['id'] as String),
        ..._list(fl['distractors']).map((m) => m['id'] as String),
      ]);
      expect(
        fallingIds.toSet().length,
        fallingIds.length,
        reason: '第 $u 单元找字 id（含按课找字组）重复',
      );
    }
  });

  test('按课找字组：目标字偏旁与题干一致，干扰字偏旁不同，目标字为该课生字', () {
    for (var u = 1; u <= 8; u++) {
      final fl = data[u]!['stepC_falling'] as Map<String, dynamic>;
      for (final g in _list(fl['lessonGroups'] ?? const [])) {
        if ((g['question'] as String).contains('要认的字')) {
          // CH-94：字形辨认组，目标字属本课，干扰字属他课。
          for (final t in _list(g['targets'])) {
            expect(t['lesson'], g['lesson'], reason: '${t['id']}');
          }
          for (final x in _list(g['distractors'])) {
            expect(x['lesson'], isNot(g['lesson']), reason: '${x['id']}');
          }
          continue;
        }
        final want = RegExp('「(.+)」')
            .firstMatch(g['question'] as String)!
            .group(1);
        expect(_list(g['targets']), isNotEmpty);
        expect(_list(g['distractors']), isNotEmpty);
        for (final t in _list(g['targets'])) {
          expect(t['radical'], want, reason: '${t['id']}');
          expect(t['lesson'], g['lesson'], reason: '${t['id']}');
        }
        for (final x in _list(g['distractors'])) {
          expect(x['radical'], isNot(want), reason: '${x['id']}');
        }
      }
    }
    // CH-94：U1、U4、U7、U8 按课找字组也改为字形辨认，偏旁组只剩教材讲偏旁的 U4 口字旁、U7 等顶层目标，不再要求按课偏旁组。
  });

  test('句中选词与选词迁移：CH-63-b 新补题的答案词含所标课次生字、选项互不相同', () {
    const added = <int, Set<String>>{
      1: {'sf8', 'sf9', 'sf10', 'sf11', 'tr7', 'tr8'},
      2: {'tr8'},
      3: {'tr7'},
      6: {'sf11'},
      8: {'tr7'},
    };
    added.forEach((u, ids) {
      final d = data[u]!;
      var seen = 0;
      for (final block in ['stepSentenceFill', 'stepTransfer']) {
        for (final q in _list((d[block] as Map)['questions'])) {
          if (!ids.contains(q['id'])) continue;
          seen++;
          final opts = (q['options'] as List).cast<String>();
          expect(opts.toSet().length, opts.length, reason: '${q['id']}');
          final ans = opts[q['answerIndex'] as int];
          expect((q['sentence'] as String).contains(ans), isFalse);
          expect(
            ans.split('').any(lessonChars[q['lesson']]!.contains) ||
                (wordTable[q['lesson']]?.contains(ans) ?? false),
            isTrue,
            reason: 'u$u ${q['id']} 「$ans」不含第 ${q['lesson']} 课生字',
          );
        }
      }
      expect(seen, ids.length, reason: '第 $u 单元补题数量');
    });
  });

  test('接龙题的接龙字是所标课次的生字，或词语表内词的共字（决定 0089、0090）', () {
    for (var u = 1; u <= 8; u++) {
      for (final q in _list(chains[u]!['items'])) {
        final p = q['params'] as Map<String, dynamic>;
        final key = (p['chain'] as Map)['startKey'] as String;
        final table = wordTable[p['lesson']] ?? const <String>{};
        // 决定 0090：来源层级依次为本课 → 同单元 → 本册词语表（取到即止）。
        final unitTable = {for (final l in unitLessons[u]!) ...?wordTable[l]};
        final volTable = wordTable.values.expand((s) => s).toSet();
        int hit(Set<String> t) => t.where((w) => w.contains(key)).length;
        expect(
          lessonChars[p['lesson']]!.contains(key) ||
              hit(table) >= 2 ||
              hit(unitTable) >= 2 ||
              hit(volTable) >= 2,
          isTrue,
          reason: q['id'] as String,
        );
      }
    }
  });
}
