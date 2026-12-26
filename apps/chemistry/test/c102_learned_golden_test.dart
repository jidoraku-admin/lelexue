// C-IN-102 golden：化学「学会了／再玩一次更牢」卡（用 buildChemistryLearned 的真实输出），
// 空进度 / 部分进度 / 全部学会 × 390×844 / 1280×800；并点到底校验直达路由。
// 更新基准：flutter test --update-goldens test/c102_learned_golden_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/chemistry_catalog.dart';
import 'package:lelexue_chemistry/growth_export.dart';
import 'package:lelexue_chemistry/learned_overview.dart';
import 'package:lelexue_chemistry/scoring/chemistry_scoring.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/growth/learned_overview.dart';
import 'package:shared/widgets/widgets.dart';

const _fake = '''
{"schema":1,"idPrefix":"chemistry.g9.v1.","dropPoint":"u01.k001",
 "knowledgePoints":[{"id":"u01.k001","title":"物质的变化"},{"id":"u01.k002","title":"氧气的性质"},{"id":"u01.k003","title":"化学式"}],
 "level2Entries":[],"playFiles":{},"lessons":[]}
''';
const _interval = Duration(hours: 24);

void main() {
  final catalog = parseChemistryCatalog(_fake);
  final t0 = DateTime.utc(2026, 12, 1, 8);
  final later = t0.add(const Duration(days: 3));

  ChemistryScoring scoring(Map<String, int> stars, {bool reviewed = false}) {
    final s = ChemistryScoring(userId: UserId('u1'), reviewInterval: _interval);
    stars.forEach((kp, level) {
      for (var i = 0; i < 5; i++) {
        s.recordAnswer(
          knowledgePointId: catalog.fullId(kp),
          level: level,
          correct: true,
          answeredAt: t0,
          questionId: 'q$i',
        );
      }
      if (reviewed) {
        s.recordReview(
          knowledgePointId: catalog.fullId(kp),
          correct: true,
          answeredAt: later,
        );
      }
    });
    return s;
  }

  SubjectLearned build(ChemistryScoring s) => buildChemistryLearned(
        scoring: s,
        names: chemistryKnowledgePointNames(catalog: catalog),
        now: later,
        interval: _interval,
      );

  final cases = <String, SubjectLearned>{
    'empty': build(scoring({})),
    'partial': build(scoring({'u01.k001': 2, 'u01.k002': 1})),
    'all': build(scoring(
        {'u01.k001': 2, 'u01.k002': 2, 'u01.k003': 2},
        reviewed: true)),
  };
  const sizes = <String, Size>{
    '390x844': Size(390, 844),
    '1280x800': Size(1280, 800),
  };

  Widget app(SubjectLearned d, void Function(SubjectCode, ReplayItem)? open) =>
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(fontFamily: 'GoldenCjk'),
        home: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: LearnedOverviewCard(subjects: [d], onOpen: open),
          ),
        ),
      );

  for (final c in cases.entries) {
    for (final s in sizes.entries) {
      testWidgets('C-IN-102 golden：${c.key} @${s.key}', (t) async {
        await t.binding.setSurfaceSize(s.value);
        addTearDown(() => t.binding.setSurfaceSize(null));
        await t.pumpWidget(app(c.value, (_, _) {}));
        await t.pumpAndSettle();
        expect(find.textContaining('薄弱'), findsNothing);
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('goldens/c102_learned_${c.key}_${s.key}.png'),
        );
      });
    }
  }

  testWidgets('C-IN-102 部分进度：点「再玩一次更牢」条目直达化学入口', (t) async {
    await t.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => t.binding.setSurfaceSize(null));
    final log = <(SubjectCode, ReplayItem)>[];
    await t.pumpWidget(app(cases['partial']!, (s, i) => log.add((s, i))));
    expect(find.text('学会了 1 个'), findsOneWidget);
    expect(find.text('再玩一次更牢 2 个'), findsOneWidget);
    await t.tap(find.text('氧气的性质 ›'));
    await t.pump();
    expect(log, hasLength(1));
    expect(log.single.$1, SubjectCode.chemistry);
    expect(log.single.$2.lessonRoute, '/subjects/chemistry');
  });
}
