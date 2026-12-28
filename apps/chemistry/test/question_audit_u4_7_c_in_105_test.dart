import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// C-IN-105：第 4–7 单元题目核对修复的防回归（依据 question-audit-2026-12-25）。
const _dir = 'assets/rj/g9a/data';

dynamic _read(String name) =>
    jsonDecode(File('$_dir/$name').readAsStringSync());

void main() {
  test('lq-u05-l2-15：只有一个正确选项（分子个数不再是对的）', () {
    final qs =
        (_read('chemistry_lesson_questions.json') as Map)['questions'] as List;
    final q = qs.firstWhere((e) => e['id'] == 'lq-u05-l2-15') as Map;
    final opts = (q['options'] as List).cast<String>();
    expect(opts.where((o) => o.contains('分子个数')), isEmpty);
    expect(q['answerIndex'], 0);
  });

  test('净水器：教材无小卵石/石英砂/蓬松棉层序，槽位只分过滤层与吸附层', () {
    final qs =
        (_read('chemistry_lesson_questions.json') as Map)['questions'] as List;
    final q = qs.firstWhere((e) => e['id'] == 'lq-u04-x3-02') as Map;
    expect(jsonEncode(q), isNot(contains('石英砂')));
    expect((q['options'] as List)[q['answerIndex'] as int], '吸附性');

    final builds = [
      ...(_read('chemistry_unit4_5_build.json') as Map)['builds'] as List,
      ...(_read('chemistry_more_build.json') as Map)['builds'] as List,
    ].where((b) => (b['id'] as String).contains('u04.build.00'));
    expect(builds.length, 1);
    for (final b in builds) {
      final s = jsonEncode(b);
      for (final w in ['石英砂', '蓬松棉', '小卵石', '细沙']) {
        expect(s, isNot(contains(w)), reason: '${b['id']} 不应出现 $w');
      }
      final slots = (b['options']['slots'] as List);
      expect(slots.length, 2);
      final parts = {for (final p in b['options']['parts'] as List) p['id']: p};
      final pl = (b['answer']['placements'] as Map);
      expect(parts[pl['sl1']]['kind'], 'filter');
      expect(parts[pl['sl2']]['kind'], 'adsorb');
      expect(parts[pl['sl2']]['label'], contains('活性炭'));
    }
  });

  test('电解水倒水分类：不写体积比 1∶2 / 2∶1', () {
    final s = File('$_dir/chemistry_pour_sort_u4_7.json').readAsStringSync();
    final data = jsonDecode(s) as Map;
    final levels = (data['levels'] ?? data['items'] ?? data['sorts']) as List?;
    final all = levels ?? const [];
    final k = jsonEncode(
      all.where((e) => e['id'] == 'ps4-u04-k005-l3').toList(),
    );
    // 该关已改由步骤排序 S4-3 覆盖（coversLevels），若再加回来也不得写体积比。
    expect(k, isNot(contains('体积比')));
    expect(k, isNot(contains('2 倍')));
    expect(k, isNot(contains('2∶1')));
  });

  test('第二批：电解水检验前先断电、碳性质解析、碳循环、CO2 无毒等措辞', () {
    final qs =
        (_read('chemistry_lesson_questions.json') as Map)['questions'] as List;
    Map q(String id) => qs.firstWhere((e) => e['id'] == id) as Map;
    final a = q('lq-u04-a2-01');
    expect((a['options'] as List)[a['answerIndex'] as int], '先切断电源');
    expect(q('lq-u04-l2-11')['explanation'], isNot(contains('元素组成的气体')));
    expect(q('lq-u06-l1-05')['explanation'], isNot(contains('最外层')));
    expect((q('lq-u06-l1-13')['options'] as List)[0], contains('CO₂'));
    expect(jsonEncode(q('lq-u05-l1-06')), isNot(contains('分子的种类')));
    expect(jsonEncode(q('lq-u06-l2-c50-04')), isNot(contains('灯火')));
    expect(jsonEncode(q('lq-u06-l2-c61-01')), isNot(contains('有机物')));
  });

  test('第五单元课题1：课本没有红磷称量实验，密闭称量用铜粉加热（图 5-1）', () {
    final ps =
        ((_read('chemistry_unit5_experiments.json') as Map)['predictions']
                as List)
            .cast<Map>();
    expect(ps.any((e) => e['id'] == 'U5-X5-1-a'), isFalse);
    final p = ps.firstWhere((e) => e['id'] == 'U5-P111-copper');
    expect(p['setup'], contains('气球'));
    expect(jsonEncode(p), isNot(contains('红磷')));
    expect(
      File('$_dir/chemistry_units.json').readAsStringSync(),
      isNot(contains('红磷密闭称量')),
    );
  });

  test('第三批：消毒、硫酸钠、拉瓦锡选项、石油、方程式计算、汽水溶解', () {
    final qs =
        (_read('chemistry_lesson_questions.json') as Map)['questions'] as List;
    Map q(String id) => qs.firstWhere((e) => e['id'] == id) as Map;
    expect(jsonEncode(q('lq-u04-l1-02')), isNot(contains('化学变化')));
    expect(jsonEncode(q('lq-u04-l2-04')), isNot(contains('电解质')));
    expect(jsonEncode(q('lq-u04-l2-25')), isNot(contains('徐寿')));
    expect(jsonEncode(q('lq-u07-l2-02')), isNot(contains('有机物')));
    expect(jsonEncode(q('lq-u06-a3-c50-02')), isNot(contains('溶解度')));
    for (final id in ['lq-u05-l2-13', 'lq-u05-l2-c50r-01']) {
      expect(jsonEncode(q(id)), isNot(contains('纯净物')));
    }
    expect(qs.any((e) => e['id'] == 'lq-u05-l2-c50r-02'), isFalse);
  });

  test('第四批：火灾自救先报警、燃着的木条、出处与化学式下标', () {
    final sort =
        (_read('chemistry_more_sort.json') as Map).values
                .whereType<List>()
                .expand((e) => e)
                .firstWhere((e) => e['id'] == 'chemistry.g9.v1.u07.sort.001')
            as Map;
    expect((sort['answer'] as Map)['order'], ['s1', 's5', 's2', 's3', 's4']);
    final flow =
        ((_read('chemistry_step_flow.json') as Map).values
                .whereType<Map>()
                .first)['chemistry.g9.v1.u07.sort.001']
            as Map;
    expect((flow['steps'] as List)[1]['action'], '报警');

    expect(
      jsonEncode(_read('chemistry_fragment_words.json')),
      contains('"燃","着","的","木","条"'),
    );

    final u4 = jsonEncode(_read('chemistry_unit4_experiments.json'));
    expect(u4, contains('实验4-2（P87）'));
    expect(u4, isNot(contains('氧气 O2')));
    expect(u4, isNot(contains('水 H2O')));
    expect(u4, isNot(contains('化学式与化合价')));
    expect(
      jsonEncode(_read('chemistry_unit6_experiments.json')),
      contains('实验 6-2（P133）'),
    );
  });

  test('第五批 T16：供氧器按教材要求，不再有加湿过滤仓', () {
    final all =
        jsonEncode(_read('chemistry_unit4_5_build.json')) +
        jsonEncode(_read('chemistry_build_run.json')) +
        jsonEncode(_read('chemistry_lesson_questions.json'));
    expect(all, isNot(contains('加湿')));
    expect(all, isNot(contains('过滤仓')));
    expect(all, contains('携带方便、操作简单、安全可靠、成本较低'));
  });

  test('第七批 O13：含杂质计算超纲，删 ps-u05-k007，fw-u05-k007 不再要求纯净物', () {
    final levels = (_read('chemistry_pour_sort.json') as Map)['levels'] as List;
    expect(levels.any((e) => e['id'] == 'ps-u05-k007'), isFalse);
    expect(
      jsonEncode(_read('chemistry_fragment_words.json')),
      isNot(contains('"纯","净","物"')),
    );
  });

  test('C-IN-106 O13：ps4-u05-k007-l3 不再含杂质/纯净物/氯酸钾，保留 3★ 关', () {
    final raw = File('$_dir/chemistry_pour_sort_u4_7.json').readAsStringSync();
    expect(raw, contains('ps4-u05-k007-l3'));
    expect(raw, isNot(contains('只能代入纯净物')));
    expect(raw, isNot(contains('含杂质的工业石灰石')));
    final l3 = ((jsonDecode(raw) as Map)['levels'] as List).firstWhere(
      (e) => e['id'] == 'ps4-u05-k007-l3',
    );
    expect(jsonEncode(l3), isNot(contains('氯酸钾')));
  });

  test('第六批 T9b/O8/O9/T15b：能量变化只分放热/吸热，无电池；石油无「工业的血液」', () {
    final levels =
        (_read('chemistry_pour_sort.json') as Map)['levels'] as List? ??
        const [];
    final raw = File('$_dir/chemistry_pour_sort.json').readAsStringSync();
    expect(raw, isNot(contains('ps-u07-k005-b')));
    for (final w in ['铅酸蓄电池', '干电池给手电筒', '煅烧石灰石', '氢氧燃料电池', '纽扣电池']) {
      expect(raw, isNot(contains(w)), reason: w);
    }
    expect(levels, isA<List>());
    expect(
      File('$_dir/chemistry_fragment_words.json').readAsStringSync(),
      isNot(contains('工业的血液')),
    );
  });

  test('第八批 O1：lq-u04-a2-02 解析不写教材没有的体积比', () {
    final list =
        (_read('chemistry_lesson_questions.json') as Map)['questions'] as List;
    final q = list.firstWhere((e) => e['id'] == 'lq-u04-a2-02') as Map;
    expect(q['explanation'], isNot(contains('体积比')));
  });

  test('终批 T10b：ps-u06-k003 常温稳定瓶里没有重复物品', () {
    final data = _read('chemistry_pour_sort.json') as Map;
    final all = (data['levels'] ?? data['items'] ?? data['sorts']) as List;
    final k = all.firstWhere(
      (e) => e['id'] == 'ps-u06-k003',
      orElse: () => <String, dynamic>{'items': <dynamic>[]},
    ) as Map;
    final labels = (k['items'] as List)
        .map((e) => e['label'] as String)
        .toList();
    expect(labels.toSet().length, labels.length);
    expect(labels.where((l) => l.contains('字画')).length, lessThanOrEqualTo(1));
  });
}
