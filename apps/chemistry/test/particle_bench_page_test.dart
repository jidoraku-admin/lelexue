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

/// 搭化学式的个数规则（已改走拖拽搭建，数据里不再有）：仅作粒子台判定与页面的测试夹具。
const _co2Raw =
    '{"tasks":[{"id":"particle-u04-formula","knowledgePointId":"chemistry.g9.v1.u04.k007","title":"积木搭化学式：搭出一个二氧化碳分子","explain":"一个二氧化碳分子由 1 个碳原子和 2 个氧原子构成。",'
    '"particles":[{"id":"c","label":"碳原子 C","atoms":{"C":1}},{"id":"o","label":"氧原子 O","atoms":{"O":1}}],'
    '"rules":[{"type":"count_equals","hint":"碳原子的个数再想想。","args":{"particle":"c","count":1}},'
    '{"type":"count_equals","hint":"氧原子的个数再想想。","args":{"particle":"o","count":2}}]}]}';

ParticleTask _co2() => parseParticleTasks(_co2Raw).single;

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

  // 水通电：拆水分子、拼分子、送进管里的操作玩法。
  Future<void> tapKey(WidgetTester t, String k) async {
    await t.ensureVisible(find.byKey(Key(k)));
    await t.tap(find.byKey(Key(k)));
    await t.pump();
  }

  Future<void> splitAll(WidgetTester t) async {
    for (var i = 0; i < 4; i++) {
      await tapKey(t, 'electro-water-$i');
    }
  }

  Future<void> sendFirst(WidgetTester t, String tube) async {
    await tapKey(t, 'electro-bubble-0');
    await tapKey(t, tube);
  }

  String msg(WidgetTester t) =>
      (t.widget(find.byKey(const Key('electro-msg'))) as Text).data!;

  testWidgets('水通电：原子不够不能拼分子，提示缺什么，不报答案', (t) async {
    await t.pumpWidget(_app(_task('particle-u04-water-ratio')));
    await tapKey(t, 'electro-make-h2');
    expect(msg(t), contains('还没有氢原子'));
    await tapKey(t, 'electro-make-o2');
    expect(msg(t), contains('还没有氧原子'));
    await tapKey(t, 'electro-water-0'); // 2 个氢、1 个氧
    await tapKey(t, 'electro-make-o2');
    expect(msg(t), contains('只剩 1 个氧原子'));
    await tapKey(t, 'electro-make-h2');
    expect(find.byKey(const Key('electro-bubble-0')), findsOneWidget);
    expect(find.text('H₂'), findsOneWidget);
  });

  testWidgets('水通电：送错管有提示、气泡退回、不报答案；之后做对也不算第一次就对', (t) async {
    await t.pumpWidget(_app(_task('particle-u04-water-ratio')));
    await tapKey(t, 'electro-water-0');
    await tapKey(t, 'electro-make-h2');
    await sendFirst(t, 'electro-tube-pos'); // 氢分子送进正极管：错
    expect(msg(t), contains('放错管了'));
    expect(msg(t), isNot(contains('氢气是')));
    expect(find.byKey(const Key('electro-bubble-0')), findsOneWidget);
    expect(
      (t.widget(find.byKey(const Key('electro-tube-pos-count'))) as Text).data,
      '气体 0 格',
    );
    await sendFirst(t, 'electro-tube-neg');
    expect(
      (t.widget(find.byKey(const Key('electro-tube-neg-count'))) as Text).data,
      '气体 1 格',
    );
  });

  testWidgets('水通电：拆 4 个水分子、拼出的气体送进两管，两管格数是学生自己数出来的', (t) async {
    final s = ChemistryScoring(userId: UserId('u'));
    final task = _task('particle-u04-water-ratio');
    await t.pumpWidget(_app(task, s: s));
    await tapKey(t, 'electro-split-all'); // 一次全拆开：8 个氢原子、4 个氧原子
    await tapKey(t, 'electro-make-h2'); // 一次拼完所有氢分子
    await tapKey(t, 'electro-make-o2');
    expect(find.byKey(const Key('electro-bubble-5')), findsOneWidget);
    // 还有气泡没送：不算完成。
    expect(find.byKey(const Key('particle-correct')), findsNothing);
    await sendFirst(t, 'electro-tube-neg'); // 同种气泡一起送
    expect(
      (t.widget(find.byKey(const Key('electro-tube-neg-count'))) as Text).data,
      '气体 4 格',
    );
    expect(find.byKey(const Key('electro-tube-neg-rising')), findsOneWidget);
    expect(find.byKey(const Key('particle-correct')), findsNothing);
    await sendFirst(t, 'electro-tube-pos');
    String banner() =>
        ((t.widget(
                  find.byKey(const Key('particle-correct')),
                ) as Container).child!
                as Text)
            .data!;
    expect(banner(), startsWith('✓ 搭对了！'));
    expect(banner(), contains('负极'));
    expect(banner(), contains('氢气'));
    expect(banner(), isNot(contains('H₂O → H₂')));
    // 终态满足数据里的比例规则（氢 4 格、氧 2 格）。
    expect(judgeParticle(task, {'h2': 4, 'o2': 2}).ok, isTrue);
  });

  testWidgets('水通电：操作到一半的画面（golden）', (t) async {
    await t.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(_app(_task('particle-u04-water-ratio')));
    await tapKey(t, 'electro-water-0');
    await tapKey(t, 'electro-water-1'); // 4 个氢原子、2 个氧原子
    await tapKey(t, 'electro-make-o2'); // 1 个氧分子气泡
    await tapKey(t, 'electro-make-h2'); // 2 个氢分子气泡
    await sendFirst(t, 'electro-tube-pos'); // 第一个气泡是氧分子
    await sendFirst(t, 'electro-tube-neg'); // 两个氢分子一起送
    await t.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/particle_electrolysis.png'),
    );
  });

  testWidgets('水通电：先送错再送对，完成页写「调整之后搭对了」', (t) async {
    String banner() =>
        ((t.widget(
                  find.byKey(const Key('particle-correct')),
                ) as Container).child!
                as Text)
            .data!;
    await t.pumpWidget(_app(_task('particle-u04-water-ratio')));
    await splitAll(t);
    await tapKey(t, 'electro-make-h2');
    await tapKey(t, 'electro-make-o2');
    await sendFirst(t, 'electro-tube-pos'); // 氢分子送进正极管：错一次
    await sendFirst(t, 'electro-tube-neg');
    await sendFirst(t, 'electro-tube-pos');
    expect(banner(), startsWith('✓ 调整之后搭对了'));
    expect(banner(), isNot(contains('✓ 搭对了！')));
  });

  testWidgets('减到 0 为止，不出现负数', (t) async {
    await t.pumpWidget(_app(_co2()));
    await t.tap(find.byKey(const Key('particle-minus-c')));
    await t.pump();
    expect(find.text('0'), findsWidgets);
    expect(find.text('-1'), findsNothing);
  });

  testWidgets('只换数据：另一任务同一页面跑通', (t) async {
    await t.pumpWidget(_app(_co2()));
    await _plus(t, 'c', 1);
    await _plus(t, 'o', 2);
    await _check(t);
    expect(find.byKey(const Key('chem-settlement')), findsOneWidget);
    expect(find.byType(SettlementPanel), findsOneWidget);
  });

  testWidgets('不累：无倒计时、无排名', (t) async {
    await t.pumpWidget(_app(_co2()));
    expect(find.byType(LinearProgressIndicator), findsNothing);
    for (final w in ['倒计时', '排名', '快点', '剩余时间']) {
      expect(find.textContaining(w), findsNothing);
    }
  });
}
