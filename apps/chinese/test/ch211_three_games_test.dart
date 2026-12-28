import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/domain/radical_pick_adapter.dart';
import 'package:lelexue_chinese/domain/unit_data.dart';

import 'volume_paths.dart';

/// CH-211：字音字形辨认改「找字」格子玩法（按读音找字）。26 课的数据一起检查。
ChineseUnitData _unit(int n) => ChineseUnitData.fromJson(
  jsonDecode(File('$testVolumeDir/chinese-unit$n.json').readAsStringSync())
      as Map<String, dynamic>,
);

void main() {
  test('每课的「字音字形辨认」：够字的课都有找字格子，目标字都是本课字，干扰字读音与目标都不同', () {
    var withGrid = 0;
    var lessons = 0;
    final noGrid = <String>[];
    for (var u = 1; u <= 8; u++) {
      final d = _unit(u);
      final nos = {...d.lessons.values}..removeWhere((l) => l <= 0);
      for (final l in nos) {
        lessons++;
        final g = buildRadicalSoundGrid(d, (_) {}, lesson: l);
        if (g == null) {
          noGrid.add('u$u-l$l');
          continue;
        }
        withGrid++;
        final targets = g.config.targets;
        final dis = g.config.distractors;
        expect(targets.length, inInclusiveRange(2, 5), reason: 'u$u l$l');
        expect(dis.length, inInclusiveRange(3, 5), reason: 'u$u l$l');
        for (final t in targets) {
          expect(d.lessons[t.id], l, reason: '目标字必须是本课字 u$u l$l ${t.prompt}');
          expect(g.question, contains(t.hint!), reason: '题干列出读音 u$u l$l');
        }
        final sounds = {for (final t in targets) t.hint};
        for (final x in dis) {
          expect(
            sounds,
            isNot(contains(x.hint)),
            reason: '干扰字读音不能与目标相同 u$u l$l ${x.prompt}',
          );
          expect(d.lessons[x.id], isNot(l), reason: 'u$u l$l ${x.prompt}');
        }
        // 目标与干扰字 id 不重复，格子里不会出现同一个字两次。
        final ids = [...targets, ...dis].map((e) => e.id).toSet();
        expect(ids.length, targets.length + dis.length, reason: 'u$u l$l');
      }
    }
    // 没有格子的课退回原三选一页，数量要少，且单独列出便于核对。
    expect(lessons, 26);
    expect(withGrid, equals(26), reason: "无格子的课：$noGrid");
  });
}
