// C-IN-207：hub 给 ChemistryScoring 设了 reviewInterval 时，3★ 记分必须带 newContext，
// 否则抛 ArgumentError，碎片拼词/三合一在 setState 里异常后页面冻结（重玩 12-28）。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/fragment_words_model.dart';
import 'package:lelexue_chemistry/content/triple_match_model.dart';
import 'package:lelexue_chemistry/scoring/chemistry_scoring.dart';
import 'package:lelexue_chemistry/slices/fragment_words/fragment_words_page.dart';
import 'package:lelexue_chemistry/slices/triple_match/triple_match_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';

ChemistryScoring _scoring() => ChemistryScoring(
  userId: UserId('u'),
  reviewInterval: const Duration(hours: 24),
);

void main() {
  testWidgets('带 reviewInterval：3★ 碎片拼词拼对一个目标，页面继续可玩', (t) async {
    final l = parseFragmentLevels(
      File('assets/rj/g9a/data/chemistry_fragment_words.json')
          .readAsStringSync(),
    ).firstWhere((l) => l.level == 3);
    await t.binding.setSurfaceSize(const Size(390, 1400));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(
      MaterialApp(
        home: FragmentWordsPage(scoring: _scoring(), level: l),
      ),
    );
    final pool = l.pool;
    for (final f in l.targets.first.answer) {
      final i = [
        for (var k = 0; k < pool.length; k++)
          if (pool[k] == f &&
              find.byKey(Key('fw-frag-$k')).evaluate().isNotEmpty)
            k,
      ].first;
      await t.tap(find.byKey(Key('fw-frag-$i')));
      await t.pump();
    }
    expect(t.takeException(), isNull);
    expect(find.textContaining('已拼好 1/'), findsOneWidget);
  });

  testWidgets('带 reviewInterval：3★ 三合一消一组，页面继续可玩', (t) async {
    final l = parseTripleLevels(
      File('assets/rj/g9a/data/chemistry_triple_match.json').readAsStringSync(),
    ).firstWhere((l) => l.level == 3);
    await t.binding.setSurfaceSize(const Size(390, 1000));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(
      MaterialApp(
        home: TripleMatchPage(scoring: _scoring(), level: l),
      ),
    );
    final g = l.groups.first.id;
    for (final k in ['name', 'symbol', 'picture']) {
      await t.tap(find.byKey(Key('tm-card-$g-$k')));
      await t.pump();
    }
    expect(t.takeException(), isNull);
    expect(find.textContaining('已消 1/'), findsOneWidget);
  });

  test('记分层契约不变：3★ 不传 newContext 仍抛错', () {
    expect(
      () => _scoring().recordAnswer(
        knowledgePointId: 'chemistry.g9.v1.u02.k001',
        level: 3,
        correct: true,
        answeredAt: DateTime.now().toUtc(),
      ),
      throwsArgumentError,
    );
  });
}
