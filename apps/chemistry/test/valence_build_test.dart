import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/valence_build_model.dart';
import 'package:lelexue_chemistry/scoring/chemistry_scoring.dart';
import 'package:lelexue_chemistry/slices/valence/valence_build_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';

ValenceLevel _level() => parseValenceLevel(
  File('assets/rj/g9a/data/chemistry_valence_build.json').readAsStringSync(),
);

void main() {
  test('数据：每题按最小整数比算出的个数与写出的化学式一致', () {
    final lv = _level();
    expect(lv.items.length, greaterThanOrEqualTo(8));
    for (final it in lv.items) {
      final f =
          '${it.pos.sym}${it.posCount == 1 ? '' : it.posCount}${it.neg.sym}${it.negCount == 1 ? '' : it.negCount}';
      const subs = '₀₁₂₃₄₅₆₇₈₉';
      final plain = it.formula.split('').map((c) {
        final i = subs.indexOf(c);
        return i < 0 ? c : '$i';
      }).join();
      expect(plain, f, reason: it.id);
      expect(it.posCount * it.pos.v, it.negCount * it.neg.v, reason: it.id);
    }
  });

  testWidgets('P +5、O −2：调到 2 个磷、5 个氧天平放平才能下一个；约不简时提示', (tester) async {
    final scoring = ChemistryScoring(userId: UserId('u'));
    await tester.pumpWidget(
      MaterialApp(
        home: ValenceBuildPage(scoring: scoring, level: _level()),
      ),
    );
    FilledButton next() =>
        tester.widget<FilledButton>(find.byKey(const Key('val-next')));
    expect(next().onPressed, isNull);
    Future<void> tapKey(String k, [int times = 1]) async {
      for (var i = 0; i < times; i++) {
        await tester.tap(find.byKey(Key(k)));
        await tester.pump();
      }
    }

    await tapKey('val-pos-plus'); // 2 磷 = +10
    await tapKey('val-neg-plus', 3); // 4 氧 = −8，还没平
    expect(next().onPressed, isNull);
    expect(find.textContaining('还没平'), findsOneWidget);
    await tapKey('val-neg-plus'); // 5 氧 = −10
    expect(find.text('P₂O₅'), findsOneWidget);
    expect(next().onPressed, isNotNull);
    await tester.tap(find.byKey(const Key('val-next')));
    await tester.pump();
    expect(find.textContaining('第 2 / 8'), findsOneWidget);
    // NaBr：1:1 是答案，开局是 2 个钠、1 个溴，必须动手；调成 2:2 平衡但不是最小比。
    expect(next().onPressed, isNull);
    await tapKey('val-neg-plus');
    expect(find.textContaining('更小的整数比'), findsOneWidget);
    expect(next().onPressed, isNull);
    await tapKey('val-pos-minus');
    await tapKey('val-neg-minus');
    expect(find.text('NaBr'), findsOneWidget);
    expect(next().onPressed, isNotNull);
  });
}
