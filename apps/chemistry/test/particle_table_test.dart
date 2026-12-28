import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/particle_bench_model.dart';
import 'package:lelexue_chemistry/scoring/chemistry_scoring.dart';
import 'package:lelexue_chemistry/slices/particle/particle_bench_page.dart';
import 'package:lelexue_chemistry/slices/particle/particle_table.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';

List<ParticleTask> _tasks() => parseParticleTasks(
  File('assets/rj/g9a/data/chemistry_particle_tasks.json').readAsStringSync(),
);

void main() {
  test('画出的原子种类和个数与化学式一致', () {
    expect(drawnElements({'H': 2, 'O': 1})..sort(), ['H', 'H', 'O']);
    expect(drawnElements({'H': 2}), ['H', 'H']);
    expect(drawnElements({'O': 2}), ['O', 'O']);
    expect(drawnElements({'C': 1}), ['C']);
    expect(drawnElements({'C': 1, 'O': 2})..sort(), ['C', 'O', 'O']);
  });

  test('每个粒子台任务的每种粒子都有原子组成可画', () {
    for (final t in _tasks().where((e) => e.mode != 'atom')) {
      for (final p in t.particles) {
        expect(p.atoms, isNotEmpty, reason: '${t.id}/${p.id}');
      }
    }
  });

  testWidgets('台面按数量把粒子画出来，加减随之变化', (t) async {
    final task = _tasks().firstWhere((e) => e.id == 'particle-u05-water');
    await t.pumpWidget(
      MaterialApp(
        home: ParticleBenchPage(
          scoring: ChemistryScoring(userId: UserId('u')),
          task: task,
        ),
      ),
    );
    expect(find.byKey(const Key('particle-draw-h2-0')), findsNothing);
    for (var i = 0; i < 2; i++) {
      await t.ensureVisible(find.byKey(const Key('particle-plus-h2')));
      await t.tap(find.byKey(const Key('particle-plus-h2')));
      await t.pump();
    }
    await t.ensureVisible(find.byKey(const Key('particle-plus-h2o')));
    await t.tap(find.byKey(const Key('particle-plus-h2o')));
    await t.pump();
    expect(find.byKey(const Key('particle-draw-h2-1')), findsOneWidget);
    expect(find.byKey(const Key('particle-draw-h2-2')), findsNothing);
    expect(find.byKey(const Key('particle-draw-h2o-0')), findsOneWidget);
    await t.tap(find.byKey(const Key('particle-minus-h2')));
    await t.pump();
    expect(find.byKey(const Key('particle-draw-h2-1')), findsNothing);
  });
}
