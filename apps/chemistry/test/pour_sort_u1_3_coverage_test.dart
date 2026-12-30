import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _dir = 'assets/rj/g9a/data';

Set<String> _keys(String file, String listKey) => {
  for (final q
      in (jsonDecode(File('$_dir/$file').readAsStringSync()) as Map)[listKey]
          as List)
    '${(q as Map)['knowledgePointId']}|${q['level'] ?? 1}',
};

void main() {
  test('第一～三单元每个出过三选一的知识点＋星级都有操作式关卡（不冒出三选一入口）', () {
    // entry 只在操作式关覆盖某个星级时才收起该星级的三选一；并掉重复关后，每个有题的
    // 知识点＋星级都必须仍有倒水、碎片拼词或三合一关，否则三选一入口会回来。
    final covered = <String>{
      for (final f
          in Directory(_dir)
              .listSync()
              .map((e) => e.path)
              .where(
                (p) => RegExp(r'chemistry_pour_sort[^/]*\.json$').hasMatch(p),
              ))
        ..._keys(f.split('/data/').last, 'levels'),
      ..._keys('chemistry_fragment_words.json', 'levels'),
      ..._keys('chemistry_triple_match.json', 'levels'),
    };
    final need = <String>{
      ..._keys('chemistry_lesson_questions.json', 'questions'),
    };
    for (var u = 1; u <= 3; u++) {
      final d = jsonDecode(
        File('$_dir/chemistry_unit${u}_questions.json').readAsStringSync(),
      ) as Map;
      for (final s in d['sets'] as List) {
        for (final q in (s as Map)['questions'] as List) {
          need.add('${(q as Map)['knowledgePointId']}|${q['level'] ?? 1}');
        }
      }
    }
    // 目录里没有的知识点（如实验探究 u02.k018）课表里没有入口，三选一也不会外露，不要求。
    final cat = jsonDecode(
      File('$_dir/chemistry_catalog.json').readAsStringSync(),
    ) as Map;
    final inCatalog = {
      for (final k in cat['knowledgePoints'] as List)
        '${cat['idPrefix']}${(k as Map)['id']}',
    };
    final missing =
        need
            .where(
              (k) =>
                  RegExp(r'\.u0[1-3]\.').hasMatch(k) &&
                  inCatalog.contains(k.split('|').first) &&
                  !covered.contains(k),
            )
            .toList()
          ..sort();
    // C-IN-316：知识点细分到 203 个后，有些细点＋星级只有三选一、还没有操作式关卡；
    // 这些点的三选一入口会保留（C-IN-281：玩法作答不足 5 次不收起），已登记在
    // test/fixtures/kp_play_gaps.json。这里只拦「新增缺口」，补上操作式关后请同步删掉登记。
    final known = (jsonDecode(File('test/fixtures/kp_play_gaps.json').readAsStringSync())
            as List)
        .cast<String>()
        .toSet();
    expect(missing.where((k) => !known.contains(k)).toList(), isEmpty);
  });
}
