import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/particle_bench_model.dart';
import 'package:lelexue_chemistry/scoring/chemistry_scoring.dart';
import 'package:lelexue_chemistry/slices/particle/particle_run_page.dart';

/// 粒子台连续出题：一个入口连着做几道，最后统一结算。
void main() {
  final all = parseParticleTasks(
    File('assets/rj/g9a/data/chemistry_particle_tasks.json').readAsStringSync(),
  );

  test('搭化学式 7 题、配平 5 题，由易到难排在数据里', () {
    final build = all.where((t) => t.rules.first.type == 'count_equals');
    final bal = all.where((t) => t.rules.first.type == 'balanced');
    expect(build.length, 7);
    expect(bal.length, 5);
    expect(build.first.id, 'particle-u04-formula-h2');
    expect(bal.first.id, 'particle-u05-mg');
  });

  testWidgets('连做两道搭化学式：中间有下一题，最后统一结算，第一题答错后再调仍能继续', (tester) async {
    final tasks = all
        .where(
          (t) =>
              t.id == 'particle-u04-formula-h2' ||
              t.id == 'particle-u04-formula-o2',
        )
        .toList();
    expect(tasks.length, 2);
    await tester.pumpWidget(
      MaterialApp(
        home: ParticleRunPage(
          scoring: ChemistryScoring(userId: UserId('u')),
          tasks: tasks,
        ),
      ),
    );
    await tester.pump();
    expect(find.text('第 1 / 2 题'), findsOneWidget);
    // 第一题 H₂：先不放就检查，看到提示；再放 2 个氢原子
    await tester.tap(find.text('检查'));
    await tester.pump();
    expect(find.byKey(const Key('particle-hint')), findsWidgets);
    for (var i = 0; i < 2; i++) {
      await tester.tap(find.byKey(const Key('particle-plus-h')));
      await tester.pump();
    }
    await tester.tap(find.text('检查'));
    await tester.pump();
    expect(find.byKey(const Key('particle-run-ok')), findsOneWidget);
    await tester.tap(find.byKey(const Key('particle-run-next')));
    await tester.pump();
    expect(find.text('第 2 / 2 题'), findsOneWidget);
    // 第二题 O₂：一次放对
    for (var i = 0; i < 2; i++) {
      await tester.tap(find.byKey(const Key('particle-plus-o')));
      await tester.pump();
    }
    await tester.tap(find.text('检查'));
    await tester.pump();
    await tester.tap(find.byKey(const Key('particle-run-next')));
    await tester.pump();
    expect(find.byKey(const Key('chem-settlement')), findsOneWidget);
  });
}
