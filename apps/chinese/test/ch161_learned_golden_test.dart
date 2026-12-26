// CH-161 golden：语文「学会了／再玩一次更牢」卡（用 buildChineseLearned 的真实输出），
// 空进度 / 部分进度 / 全部学会 × 390×844 / 1280×800；并点到底校验直达路由。
// 更新基准：flutter test --update-goldens test/ch161_learned_golden_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/domain/chinese_growth.dart';
import 'package:lelexue_chinese/domain/mastery.dart';
import 'package:lelexue_chinese/learned_overview.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/growth/learned_overview.dart';
import 'package:shared/widgets/widgets.dart';

void main() {
  const a = 'chinese.g3.v1.u01.k101';
  const b = 'chinese.g3.v1.u01.k102';
  const c = 'chinese.g3.v1.u01.k103';
  final names = {a: '课一（识字）', b: '课二（识字）', c: '课三（识字）'};
  const ans = AnswerRecord(correct: true);

  ChineseGrowth g(Map<String, int> stars) => ChineseGrowth(states: {
        for (final e in stars.entries)
          e.key: KnowledgeState(stars: e.value, answers: [ans]),
      });

  SubjectLearned build(Map<String, int> stars) =>
      buildChineseLearned(growth: g(stars), names: names);

  final cases = <String, SubjectLearned>{
    'empty': build({}),
    'partial': build({a: 2, b: 1, c: 1}),
    'all': build({a: 2, b: 3, c: 2}),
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

  for (final cs in cases.entries) {
    for (final s in sizes.entries) {
      testWidgets('CH-161 golden：${cs.key} @${s.key}', (t) async {
        await t.binding.setSurfaceSize(s.value);
        addTearDown(() => t.binding.setSurfaceSize(null));
        await t.pumpWidget(app(cs.value, (_, _) {}));
        await t.pumpAndSettle();
        expect(find.textContaining('薄弱'), findsNothing);
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('goldens/ch161_learned_${cs.key}_${s.key}.png'),
        );
      });
    }
  }

  testWidgets('CH-161 部分进度：点「再玩一次更牢」条目直达语文入口', (t) async {
    await t.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => t.binding.setSurfaceSize(null));
    final log = <(SubjectCode, ReplayItem)>[];
    await t.pumpWidget(app(cases['partial']!, (s, i) => log.add((s, i))));
    expect(find.text('学会了 1 个'), findsOneWidget);
    expect(find.text('再玩一次更牢 2 个'), findsOneWidget);
    await t.tap(find.text('课二（识字） ›'));
    await t.pump();
    expect(log, hasLength(1));
    expect(log.single.$1, SubjectCode.chinese);
    expect(log.single.$2.lessonRoute, '/subjects/chinese');
  });
}
