// S-81-m：用真实内容包名称表核对首页卡片的「已学课数」（hub 首页与成长页同口径）。
import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/chemistry_edition.dart'
    show ChemistryEditions;
import 'package:lelexue_hub/growth_wiring.dart';
import 'package:lelexue_physics/growth/growth.dart'
    show physicsKnowledgePointId;
import 'package:shared/core/subject_code.dart';
import 'package:shared/growth/growth_summary.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // 化学资源路径依赖册别；生产环境启动时从 editions.json 装入，测试里同样装入缺省册。
  setUpAll(() {
    ChemistryEditions.parse(
      File('../chemistry/assets/editions.json').readAsStringSync(),
    ).install(null, null);
  });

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

  test('英语：名称表内的知识点编号计入已学，表外编号不计', () async {
    final d = await defaultGrowthLoaders[SubjectCode.english]!();
    final now = DateTime.utc(2026, 12, 29);
    int learned(List<String> ids) => GrowthSummary.build(
          records: {
            SubjectCode.english: [
              for (final id in ids)
                MasteryRecord(knowledgePointId: id, level: 1, achievedAt: now),
            ],
          },
          names: {SubjectCode.english: d.names},
          totalOnline: {SubjectCode.english: d.total},
          now: now,
        ).subjects.firstWhere((e) => e.subject == SubjectCode.english).learnedCount;
    expect(learned([d.names.keys.first]), 1);
    expect(learned(['not-in-table']), 0);
  });

  for (final s in [
    SubjectCode.math,
    SubjectCode.chinese,
    SubjectCode.chemistry,
  ]) {
    test('${s.name}：名称表内的知识点编号计入已学，表外编号不计', () async {
      final d = await defaultGrowthLoaders[s]!();
      final now = DateTime.utc(2026, 12, 29);
      int learned(List<String> ids) => GrowthSummary.build(
            records: {
              s: [
                for (final id in ids)
                  MasteryRecord(knowledgePointId: id, level: 1, achievedAt: now),
              ],
            },
            names: {s: d.names},
            totalOnline: {s: d.total},
            now: now,
          ).subjects.firstWhere((e) => e.subject == s).learnedCount;
      expect(learned([d.names.keys.first]), 1);
      expect(learned(d.names.keys.take(2).toList()), 2);
      expect(learned(['not-in-table']), 0);
    });
  }

  test('降级：物理名称表读取超时或为空时，该科缺席，其余科照常', () async {
    final real = await defaultGrowthLoaders[SubjectCode.math]!();
    final w = await loadGrowthWiring(
      timeout: const Duration(milliseconds: 50),
      loaders: {
        SubjectCode.math: () async => real,
        // 物理读取超时。
        SubjectCode.physics: () =>
            Completer<SubjectGrowthData>().future,
        // 英语名称表为空。
        SubjectCode.english: () async => SubjectGrowthData(
              names: const {},
              total: 0,
              dueCount: (_) async => 0,
            ),
      },
    );
    expect(w.catalog.names.containsKey(SubjectCode.math), isTrue);
    expect(w.catalog.names.containsKey(SubjectCode.physics), isFalse);
    expect(w.catalog.names.containsKey(SubjectCode.english), isFalse);
  });
}
