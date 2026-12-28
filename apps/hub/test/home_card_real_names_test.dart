// S-81-m：用真实内容包名称表核对首页卡片的「已学课数」（hub 首页与成长页同口径）。
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_hub/growth_wiring.dart';
import 'package:lelexue_physics/growth/growth.dart'
    show physicsKnowledgePointId;
import 'package:shared/core/subject_code.dart';
import 'package:shared/growth/growth_summary.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('五科真实名称表都非空且总数与名称数一致', () async {
    for (final s in SubjectCode.values) {
      final d = await defaultGrowthLoaders[s]!();
      expect(d.names, isNotEmpty, reason: s.name);
      expect(d.total, d.names.length, reason: s.name);
    }
  });

  test('物理：闯关知识点编号在名称表内计入已学；boss 与页面键编号不在表内', () async {
    final d = await defaultGrowthLoaders[SubjectCode.physics]!();
    final now = DateTime.utc(2026, 12, 28);
    GrowthSummary build(List<String> ids) => GrowthSummary.build(
          records: {
            SubjectCode.physics: [
              for (final id in ids)
                MasteryRecord(knowledgePointId: id, level: 1, achievedAt: now),
            ],
          },
          names: {SubjectCode.physics: d.names},
          totalOnline: {SubjectCode.physics: d.total},
          now: now,
        );
    int learned(GrowthSummary s) => s.subjects
        .firstWhere((e) => e.subject == SubjectCode.physics)
        .learnedCount;

    // 闯关 p1 → 第一单元 k001，在表内。
    expect(learned(build([physicsKnowledgePointId('ch01', 'p1')])), 1);
    // boss（k900）与页面键（哈希）上报的编号不在名称表内，首页不计入：真因在物理侧事件键。
    expect(d.names.containsKey(physicsKnowledgePointId('ch01', 'boss')), isFalse);
    expect(learned(build([physicsKnowledgePointId('ch01', 'boss')])), 0);
  });
}
