// C-IN-200：碎片拼词、三合一的语义标签须互不相同（槽位/目标行/碎片、名称/符号/图），
// 否则按字找控件（读屏、自动化）会点到别的控件，表现为「点了没反应」。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/fragment_words_model.dart';
import 'package:lelexue_chemistry/content/triple_match_model.dart';
import 'package:lelexue_chemistry/scoring/chemistry_scoring.dart';
import 'package:lelexue_chemistry/slices/fragment_words/fragment_words_page.dart';
import 'package:lelexue_chemistry/slices/triple_match/triple_match_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';

void main() {
  testWidgets('碎片拼词：放入槽位后，碎片池与槽位标签不同', (t) async {
    final h = t.ensureSemantics();
    final l = parseFragmentLevels(
      File('assets/rj/g9a/data/chemistry_fragment_words.json')
          .readAsStringSync(),
    ).firstWhere((l) => l.id == 'fw-u02-k016-l3');
    await t.binding.setSurfaceSize(const Size(390, 1400));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(
      MaterialApp(
        home: FragmentWordsPage(
          scoring: ChemistryScoring(userId: UserId('u')),
          level: l,
        ),
      ),
    );
    final pool = l.pool;
    for (final f in ['二', '氧', '化']) {
      final i = [
        for (var k = 0; k < pool.length; k++)
          if (pool[k] == f &&
              find.byKey(Key('fw-frag-$k')).evaluate().isNotEmpty)
            k,
      ].first;
      await t.tap(find.byKey(Key('fw-frag-$i')));
      await t.pump();
    }
    expect(find.bySemanticsLabel('第 3 格已放：化，点按撤回'), findsOneWidget);
    expect(find.bySemanticsLabel('碎片：硫'), findsOneWidget);
    // 「化」槽位与碎片池里剩下的「化」标签不同：按字找碎片不会点到槽位。
    expect(find.bySemanticsLabel('碎片：化'), findsWidgets);
    await t.tap(find.bySemanticsLabel('碎片：硫'));
    await t.pump();
    expect(find.textContaining('已拼好 1/4'), findsOneWidget);
    h.dispose();
  });

  testWidgets('三合一：名称、符号、图三张卡标签带类型前缀', (t) async {
    final h = t.ensureSemantics();
    final l = parseTripleLevels(
      File('assets/rj/g9a/data/chemistry_triple_match.json').readAsStringSync(),
    ).firstWhere((l) => l.id == 'tm-u03-k007-b');
    await t.binding.setSurfaceSize(const Size(390, 1000));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(
      MaterialApp(
        home: TripleMatchPage(
          scoring: ChemistryScoring(userId: UserId('u')),
          level: l,
        ),
      ),
    );
    expect(find.bySemanticsLabel('名称：汞'), findsOneWidget);
    expect(find.bySemanticsLabel('符号：Hg'), findsOneWidget);
    await t.tap(find.bySemanticsLabel('名称：汞'));
    await t.tap(find.bySemanticsLabel('符号：Hg'));
    await t.pump();
    await t.tap(find.byKey(const Key('tm-card-el2-hg-picture')));
    await t.pump();
    expect(find.textContaining('已消 1/3'), findsOneWidget);
    h.dispose();
  });
}
