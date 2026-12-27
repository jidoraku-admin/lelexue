import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/pour_sort_model.dart';

void main() {
  test('第一至三单元应用与迁移倒水分类：可解析、id 不与已有关卡重复、瓶名无「错误：」', () {
    const dir = 'assets/rj/g9a/data/';
    final seen = <String>{};
    for (final f in [
      'chemistry_pour_sort.json',
      'chemistry_pour_sort_u1_3.json',
      'chemistry_pour_sort_u4_7.json',
    ]) {
      for (final l in parsePourLevels(File('$dir$f').readAsStringSync())) {
        seen.add(l.id);
      }
    }
    var total = 0;
    for (final u in ['u01', 'u02', 'u03']) {
      final levels = parsePourLevels(
        File('${dir}chemistry_pour_sort_u1_3_$u.json').readAsStringSync(),
      );
      for (final l in levels) {
        total++;
        expect(seen.add(l.id), isTrue, reason: '${l.id} 重复');
        expect(l.knowledgePointId, contains('.$u.'), reason: l.id);
        expect(l.items.length, inInclusiveRange(4, 8), reason: l.id);
        for (final b in l.bottles) {
          expect(b.name.startsWith('错误'), isFalse, reason: '${l.id} ${b.name}');
        }
      }
    }
    // 原 39 关，去掉 6 关与已有关卡重复的（k011/k016/k017 的 l3 与 u3 的 k003/k004/k005 的 l3）；
    // 倒水整改（#8264）并掉第二、三单元 3 关后为 30；
    // 第一单元整改再去掉 4 关：k002-l2/-l3（仪器归位等操作玩法已覆盖），
    // 以及没有课表入口、玩不到的 k018-l1/-l2（实验探究不在目录知识点里）。
    expect(total, 26);
  });
}
