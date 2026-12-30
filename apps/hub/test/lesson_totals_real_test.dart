// 口径统一：首页卡、学科页、进度环的「课」都按各科课表里的课算（不是知识点）。
// 用真实内容包核对五科课数，并与知识点数分开写。
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_hub/growth_wiring.dart';
import 'package:shared/core/subject_code.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const expected = {
    SubjectCode.math: 38, // 本册课数，不含综合与实践拓展课（数学首页「已学 N / 38 课」同口径）
    SubjectCode.english: 18, // 6 个单元 × 3 课
    SubjectCode.chinese: 26, // 课本目录 8 个单元的课
    SubjectCode.physics: 28, // 6 章的节
    SubjectCode.chemistry: 28, // 7 个单元的课题、实验活动、跨学科实践
  };

  for (final e in expected.entries) {
    test('${e.key.name}：课表课数 ${e.value}，且与知识点总数分开', () async {
      final d = await defaultGrowthLoaders[e.key]!();
      expect(d.lessons.length, e.value);
      // 课键唯一。
      expect({for (final l in d.lessons) l.key}.length, d.lessons.length);
      // 有知识点挂接的课，挂的知识点都在名称表里（没有悬空编号）。
      for (final l in d.lessons) {
        for (final k in l.kpIds) {
          expect(d.names.containsKey(k), isTrue, reason: '${e.key.name} ${l.key} $k');
        }
      }
      // ignore: avoid_print
      print('${e.key.name}: 课 ${d.lessons.length}，知识点 ${d.total}');
    });
  }
}
