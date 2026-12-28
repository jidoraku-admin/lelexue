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

  test('配平 5 题，由易到难排在数据里；搭化学式已改走拖拽搭建', () {
    final build = all.where(
      (t) => t.rules.first.type == 'count_equals' && t.mode != 'atom',
    );
    final bal = all.where((t) => t.rules.first.type == 'balanced');
    expect(build, isEmpty);
    expect(bal.length, 5);
    expect(bal.first.id, 'particle-u05-mg');
  });

  testWidgets('连做两道配平：中间有下一题，最后统一结算，第一题答错后再调仍能继续', (tester) async {
    final tasks = all
        .where((t) => t.id == 'particle-u05-mg' || t.id == 'particle-u05-p')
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
    Future<void> plus(String id, int n) async {
      for (var i = 0; i < n; i++) {
        await tester.ensureVisible(find.byKey(Key('particle-plus-$id')));
        await tester.tap(find.byKey(Key('particle-plus-$id')));
        await tester.pump();
      }
    }

    Future<void> check() async {
      await tester.ensureVisible(find.text('检查'));
      await tester.tap(find.text('检查'));
      await tester.pump();
    }

    // 第一题镁燃烧：先不放就检查，看到提示；再按 2Mg + O₂ → 2MgO 放
    await check();
    expect(find.byKey(const Key('particle-hint')), findsWidgets);
    await plus('mg', 2);
    await plus('o2', 1);
    await plus('mgo', 2);
    await check();
    expect(find.byKey(const Key('particle-run-ok')), findsOneWidget);
    await tester.tap(find.byKey(const Key('particle-run-next')));
    await tester.pump();
    expect(find.text('第 2 / 2 题'), findsOneWidget);
    // 第二题红磷燃烧：4P + 5O₂ → 2P₂O₅，一次放对
    await plus('p', 4);
    await plus('o2', 5);
    await plus('p2o5', 2);
    await check();
    await tester.tap(find.byKey(const Key('particle-run-next')));
    await tester.pump();
    expect(find.byKey(const Key('chem-settlement')), findsOneWidget);
  });
}
