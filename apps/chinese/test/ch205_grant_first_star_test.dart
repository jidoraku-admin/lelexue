import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/domain/chinese_growth.dart';
import 'package:lelexue_chinese/domain/mastery.dart';

// CH-205（总监决定）：做完练习步骤给 1★，不改 2★、3★ 门槛，同一知识点不重复计。
void main() {
  Map<String, dynamic> j(String p) =>
      jsonDecode(File(p).readAsStringSync()) as Map<String, dynamic>;
  final m = ChineseMastery.fromJson(
    j('mastery-rules/chinese.json'),
    j('mastery-rules/chinese-xp.json'),
  );
  const kp = 'chinese.g3.v1.u1.k01';

  test('首次做完：1★、记 1★ 经验、新星级 [1]', () {
    final g = ChineseGrowth();
    final u = g.grantFirstStar(m, kp);
    expect(u.newStars, [1]);
    expect(g.states[kp]!.stars, 1);
    expect(g.totalXp, m.xpPerStar[1]);
    expect(g.totalXp, greaterThan(0));
  });

  test('重复做完不刷：已有 1★ 不再加经验、不再上报', () {
    final g = ChineseGrowth()..grantFirstStar(m, kp);
    final xp = g.totalXp;
    final u = g.grantFirstStar(m, kp);
    expect(u.newStars, isEmpty);
    expect(g.totalXp, xp);
  });

  test('已有 2★ 不降星、不加经验', () {
    final g = ChineseGrowth(states: {kp: const KnowledgeState(stars: 2)});
    final u = g.grantFirstStar(m, kp);
    expect(u.newStars, isEmpty);
    expect(g.states[kp]!.stars, 2);
    expect(g.totalXp, 0);
  });

  test('给的 1★ 不抬高 2★ 门槛：之后仍须答够才升 2★', () {
    final g = ChineseGrowth()..grantFirstStar(m, kp);
    final u = g.record(m, kp, 'match', true);
    expect(g.states[kp]!.stars, lessThan(2));
    expect(u.newStars, isNot(contains(2)));
  });
}
