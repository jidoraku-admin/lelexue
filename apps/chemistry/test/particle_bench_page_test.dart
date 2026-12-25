import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/particle_bench_model.dart';
import 'package:lelexue_chemistry/scoring/chemistry_scoring.dart';
import 'package:lelexue_chemistry/slices/particle/particle_bench_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/widgets/widgets.dart';

ParticleTask _task(String id) => parseParticleTasks(
  File('assets/rj/g9a/data/chemistry_particle_tasks.json').readAsStringSync(),
).firstWhere((t) => t.id == id);

Widget _app(ParticleTask t, {ChemistryScoring? s}) => MaterialApp(
  home: ParticleBenchPage(
    scoring: s ?? ChemistryScoring(userId: UserId('u')),
    task: t,
  ),
);

Future<void> _plus(WidgetTester t, String id, int n) async {
  for (var i = 0; i < n; i++) {
    await t.ensureVisible(find.byKey(Key('particle-plus-$id')));
    await t.tap(find.byKey(Key('particle-plus-$id')));
    await t.pump();
  }
}

Future<void> _check(WidgetTester t) async {
  await t.ensureVisible(find.text('检查'));
  await t.tap(find.text('检查'));
  await t.pump();
}

void main() {
  testWidgets('配平：错了只提示方向、可继续调；配对后完成并出休息提示', (t) async {
    await t.pumpWidget(_app(_task('particle-u05-water')));
    await _plus(t, 'h2', 1);
    await _plus(t, 'o2', 1);
    await _plus(t, 'h2o', 1);
    await _check(t);
    expect(find.byKey(const Key('particle-hint')), findsOneWidget);
    expect(find.byKey(const Key('particle-done')), findsNothing);
    await _plus(t, 'h2', 1);
    await _plus(t, 'h2o', 1);
    await _check(t);
    expect(find.byKey(const Key('chem-settlement')), findsOneWidget);
    expect(find.byType(SettlementPanel), findsOneWidget);
    // 决定 0094：结算页 golden 图，证明乐乐、星级、下一步已渲染。
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/particle_bench_settlement.png'),
    );
  });

  testWidgets('水通电比例：提示区分缺一种、氢气偏少、偏多，完成页写出方程式', (t) async {
    await t.pumpWidget(_app(_task('particle-u04-water-ratio')));
    String hint() =>
        (t.widget(find.byKey(const Key('particle-hint'))) as Text).data!;
    await _plus(t, 'h2', 1);
    await _check(t);
    expect(hint(), contains('还缺一种'));
    await _plus(t, 'o2', 1);
    await _plus(t, 'o2', 1);
    await _check(t);
    expect(hint(), contains('放少了'));
    await _plus(t, 'h2', 4);
    await _check(t);
    expect(hint(), contains('放多了'));
  });

  testWidgets('水通电比例：一次搭对写明负极氢气；先错后对不再写「搭对了」与别灰心矛盾', (t) async {
    String banner() =>
        ((t.widget(
                  find.byKey(const Key('particle-correct')),
                ) as Container).child!
                as Text)
            .data!;
    await t.pumpWidget(_app(_task('particle-u04-water-ratio')));
    await _plus(t, 'h2', 2);
    await _plus(t, 'o2', 1);
    await _check(t);
    expect(banner(), startsWith('✓ 搭对了！'));
    expect(banner(), contains('负极'));
    expect(banner(), contains('氢气'));

    await t.pumpWidget(const SizedBox());
    await t.pumpWidget(_app(_task('particle-u04-water-ratio')));
    await _plus(t, 'h2', 1);
    await _plus(t, 'o2', 1);
    await _check(t);
    await _plus(t, 'h2', 1);
    await _check(t);
    expect(banner(), startsWith('✓ 调整之后搭对了'));
    expect(banner(), isNot(contains('✓ 搭对了！')));
  });

  testWidgets('减到 0 为止，不出现负数', (t) async {
    await t.pumpWidget(_app(_task('particle-u04-formula')));
    await t.tap(find.byKey(const Key('particle-minus-c')));
    await t.pump();
    expect(find.text('0'), findsWidgets);
    expect(find.text('-1'), findsNothing);
  });

  testWidgets('只换数据：另一任务同一页面跑通', (t) async {
    await t.pumpWidget(_app(_task('particle-u04-formula')));
    await _plus(t, 'c', 1);
    await _plus(t, 'o', 2);
    await _check(t);
    expect(find.byKey(const Key('chem-settlement')), findsOneWidget);
    expect(find.byType(SettlementPanel), findsOneWidget);
  });

  testWidgets('不累：无倒计时、无排名', (t) async {
    await t.pumpWidget(_app(_task('particle-u04-formula')));
    expect(find.byType(LinearProgressIndicator), findsNothing);
    for (final w in ['倒计时', '排名', '快点', '剩余时间']) {
      expect(find.textContaining(w), findsNothing);
    }
  });
}
