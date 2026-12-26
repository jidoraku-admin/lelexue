import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// C-IN-105：第 4–7 单元题目核对修复的防回归（依据 question-audit-2026-12-25）。
const _dir = 'assets/rj/g9a/data';

dynamic _read(String name) =>
    jsonDecode(File('$_dir/$name').readAsStringSync());

void main() {
  test('lq-u05-l2-15：只有一个正确选项（分子个数不再是对的）', () {
    final qs = (_read('chemistry_lesson_questions.json') as Map)['questions']
        as List;
    final q = qs.firstWhere((e) => e['id'] == 'lq-u05-l2-15') as Map;
    final opts = (q['options'] as List).cast<String>();
    expect(opts.where((o) => o.contains('分子个数')), isEmpty);
    expect(q['answerIndex'], 0);
  });

  test('净水器：教材无小卵石/石英砂/蓬松棉层序，槽位只分过滤层与吸附层', () {
    final qs = (_read('chemistry_lesson_questions.json') as Map)['questions']
        as List;
    final q = qs.firstWhere((e) => e['id'] == 'lq-u04-x3-02') as Map;
    expect(jsonEncode(q), isNot(contains('石英砂')));
    expect((q['options'] as List)[q['answerIndex'] as int], '吸附性');

    final builds = [
      ...(_read('chemistry_unit4_5_build.json') as Map)['builds'] as List,
      ...(_read('chemistry_more_build.json') as Map)['builds'] as List,
    ].where((b) => (b['id'] as String).contains('u04.build.00'));
    expect(builds.length, 2);
    for (final b in builds) {
      final s = jsonEncode(b);
      for (final w in ['石英砂', '蓬松棉', '小卵石', '细沙']) {
        expect(s, isNot(contains(w)), reason: '${b['id']} 不应出现 $w');
      }
      final slots = (b['options']['slots'] as List);
      expect(slots.length, 2);
      final parts = {
        for (final p in b['options']['parts'] as List) p['id']: p,
      };
      final pl = (b['answer']['placements'] as Map);
      expect(parts[pl['sl1']]['kind'], 'filter');
      expect(parts[pl['sl2']]['kind'], 'adsorb');
      expect(parts[pl['sl2']]['label'], contains('活性炭'));
    }
  });

  test('电解水倒水分类：不写体积比 1∶2 / 2∶1', () {
    final s = File('$_dir/chemistry_pour_sort.json').readAsStringSync();
    final data = jsonDecode(s) as Map;
    final levels = (data['levels'] ?? data['items'] ?? data['sorts']) as List?;
    final all = levels ?? const [];
    final k = jsonEncode(all.where((e) => e['id'] == 'ps-u04-k005').toList());
    expect(k, contains('ps-u04-k005'));
    expect(k, isNot(contains('体积比')));
    expect(k, isNot(contains('2 倍')));
    expect(k, isNot(contains('2∶1')));
  });

  test('第二批：电解水检验前先断电、碳性质解析、碳循环、CO2 无毒等措辞', () {
    final qs = (_read('chemistry_lesson_questions.json') as Map)['questions']
        as List;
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

  test('U5-X5-1-a：红磷密闭称量不再冒充教材实验 5-1', () {
    final p = ((_read('chemistry_unit5_experiments.json') as Map)['predictions']
            as List)
        .firstWhere((e) => e['id'] == 'U5-X5-1-a') as Map;
    expect(p['setup'], isNot(contains('教材实验 5-1')));
    expect(p['source'], isNot(contains('实验 5-1')));
    expect(p['source'], contains('P125'));
    expect(
      File('$_dir/chemistry_units.json').readAsStringSync(),
      isNot(contains('实验 5-1 现象预测')),
    );
  });

  test('第三批：消毒、硫酸钠、拉瓦锡选项、石油、方程式计算、汽水溶解', () {
    final qs = (_read('chemistry_lesson_questions.json') as Map)['questions']
        as List;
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
}
