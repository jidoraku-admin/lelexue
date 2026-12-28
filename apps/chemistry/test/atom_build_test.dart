import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/particle_bench_model.dart';
import 'package:lelexue_chemistry/scoring/chemistry_scoring.dart';
import 'package:lelexue_chemistry/slices/particle/atom_view.dart';
import 'package:lelexue_chemistry/slices/particle/particle_bench_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';

ParticleTask _task(String id) => parseParticleTasks(
  File('assets/rj/g9a/data/chemistry_particle_tasks.json').readAsStringSync(),
).firstWhere((t) => t.id == id);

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
  test('搭氯化钠：钠离子和氯离子 1 对 1 才算对', () {
    final t = _task('atom-u03-nacl');
    expect(judgeParticle(t, {'na': 1, 'cl': 1}).ok, isTrue);
    expect(judgeParticle(t, {'na': 2, 'cl': 2}).ok, isTrue);
    expect(judgeParticle(t, {'na': 1, 'cl': 2}).ok, isFalse);
    expect(judgeParticle(t, {'na': 1, 'cl': 0}).ok, isFalse);
  });

  test('课本没讲的两个电荷的离子（镁离子、氧离子）不出现在搭原子题里', () {
    final ids = parseParticleTasks(
      File('assets/rj/g9a/data/chemistry_particle_tasks.json')
          .readAsStringSync(),
    ).map((t) => t.id);
    expect(ids, isNot(contains('atom-u03-mg-ion')));
    expect(ids, isNot(contains('atom-u03-o-ion')));
  });

  test('电子按 2、8、8 层排布；带电文字由质子数与电子数之差算出', () {
    expect(electronShells(11), [2, 8, 1]);
    expect(electronShells(18), [2, 8, 8]);
    expect(electronShells(0), isEmpty);
    expect(electronShells(20), [2, 8, 8, 2]);
    expect(electronShells(8), [2, 6]);
    expect(atomChargeText(11, 11), contains('不显电性'));
    expect(atomChargeText(11, 10), contains('1 个单位正电荷'));
    expect(atomChargeText(17, 18), contains('1 个单位负电荷'));
    expect(atomChargeText(12, 10), contains('2 个单位正电荷'));
  });

  test('八道搭原子题都在数据里且判定符合教材', () {
    for (final (id, p, e) in [
      ('atom-u03-c', 6, 6),
      ('atom-u03-na', 11, 11),
      ('atom-u03-na-ion', 11, 10),
      ('atom-u03-cl-ion', 17, 18),
      ('atom-u03-o-shell', 8, 8),
      ('atom-u03-o', 8, 8),
      ('atom-u03-h', 1, 1),
      ('atom-u03-c-same', 6, 6),
    ]) {
      final t = _task(id);
      expect(t.mode, 'atom');
      expect(judgeParticle(t, {'p': p, 'n': 0, 'e': e}).ok, isTrue, reason: id);
      expect(
        judgeParticle(t, {'p': p, 'n': 9, 'e': e}).ok,
        isTrue,
        reason: '中子数不影响',
      );
      expect(judgeParticle(t, {'p': p, 'n': 0, 'e': e + 1}).ok, isFalse);
      expect(judgeParticle(t, {'p': p + 1, 'n': 0, 'e': e}).ok, isFalse);
    }
  });

  testWidgets('钠离子：先放成原子再去掉一个电子，台面读数随之变化，检查通过', (t) async {
    await t.pumpWidget(
      MaterialApp(
        home: ParticleBenchPage(
          scoring: ChemistryScoring(userId: UserId('u')),
          task: _task('atom-u03-na-ion'),
        ),
      ),
    );
    await _plus(t, 'p', 11);
    await _plus(t, 'n', 12);
    await _plus(t, 'e', 11);
    expect(find.textContaining('电子层排布 2、8、1'), findsOneWidget);
    expect(find.text('质子数 = 电子数，整体不显电性'), findsOneWidget);
    await _check(t);
    expect(find.byKey(const Key('particle-hint')), findsOneWidget);
    await t.tap(find.byKey(const Key('particle-minus-e')));
    await t.pump();
    expect(find.textContaining('整体带 1 个单位正电荷'), findsOneWidget);
    expect(find.textContaining('电子层排布 2、8'), findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/atom_build_na_ion.png'),
    );
    await _check(t);
    expect(find.byKey(const Key('chem-settlement')), findsOneWidget);
  });

  testWidgets('搭离子题干写明目标离子；电子可一次加 5 个', (t) async {
    await t.pumpWidget(
      MaterialApp(
        home: ParticleBenchPage(
          scoring: ChemistryScoring(userId: UserId('u')),
          task: _task('atom-u03-cl-ion'),
        ),
      ),
    );
    expect(
      t.widget<Text>(find.byKey(const Key('particle-atom-goal'))).data,
      contains('氯离子 Cl⁻'),
    );
    for (var i = 0; i < 3; i++) {
      await t.ensureVisible(find.byKey(const Key('particle-plus5-e')));
      await t.tap(find.byKey(const Key('particle-plus5-e')));
      await t.pump();
    }
    expect(find.text('15'), findsWidgets);
    await t.ensureVisible(find.byKey(const Key('particle-plus5-e')));
    await t.tap(find.byKey(const Key('particle-plus5-e')));
    await t.pump();
    expect(
      t.widget<Text>(find.byKey(const Key('particle-count-e'))).data,
      '20',
    );
  });
}
