// 配图渲染场景：名字、画面、可选的操作（点按钮切到某个状态）。
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show Slider;
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/slices/learn/figures/figures_u4_7.dart';
import 'package:lelexue_chemistry/slices/learn/figures/u05/balance_figure.dart';
import 'package:lelexue_chemistry/slices/learn/figures/u05/balance_model.dart';

class FigureScenario {
  FigureScenario(this.name, this.build, {this.act});
  final String name;
  final Widget Function() build;
  final Future<void> Function(WidgetTester t)? act;
}

Future<void> _tap(WidgetTester t, String k) async {
  await t.tap(find.byKey(Key(k)));
  await t.pump(const Duration(milliseconds: 100));
}

/// 按登记表里的键渲染（FIG_KEYS 里逗号分隔的键；缺省渲染全部）。
List<FigureScenario> figureScenarios() => [
  for (final k in kFiguresU4to7.keys)
    FigureScenario(
      'reg_${k.replaceAll('.', '_').replaceAll('#', '_s')}',
      () => Builder(builder: kFiguresU4to7[k]!),
    ),
  ...extraScenarios(),
];

List<FigureScenario> extraScenarios() => [
  FigureScenario('pur_book', () => Builder(builder: kFiguresU4to7['u04.x3#2']!), act: (t) async {
    await _tap(t, 'pur-k-0');
    await t.drag(find.byType(Slider), const Offset(450, 0));
  }),
  FigureScenario('pur_home', () => Builder(builder: kFiguresU4to7['u04.x3#2']!), act: (t) => t.drag(find.byType(Slider), const Offset(450, 0))),
  FigureScenario('o2s_on', () => Builder(builder: kFiguresU4to7['u05.x4#3']!), act: (t) => t.drag(find.byType(Slider), const Offset(900, 0))),
  FigureScenario('o2s_off', () => Builder(builder: kFiguresU4to7['u05.x4#3']!), act: (t) async {
    await _tap(t, 'o2s-m-0');
    await t.drag(find.byType(Slider), const Offset(900, 0));
  }),
  FigureScenario('elec_mid', () => Builder(builder: kFiguresU4to7['u04.l2#2']!), act: (t) => t.drag(find.byType(Slider), const Offset(450, 0))),
  FigureScenario('elec_h2', () => Builder(builder: kFiguresU4to7['u04.l2#2']!), act: (t) async {
    await t.drag(find.byType(Slider), const Offset(900, 0));
    await _tap(t, 'elec-test-1');
  }),
  FigureScenario('elec_o2', () => Builder(builder: kFiguresU4to7['u04.l2#2']!), act: (t) async {
    await t.drag(find.byType(Slider), const Offset(900, 0));
    await _tap(t, 'elec-test-2');
  }),
  FigureScenario('co2t_lime', () => Builder(builder: kFiguresU4to7['u06.a3#3']!), act: (t) => t.drag(find.byType(Slider), const Offset(900, 0))),
  FigureScenario('co2t_litmus', () => Builder(builder: kFiguresU4to7['u06.a3#3']!), act: (t) async {
    await _tap(t, 'co2t-r-1');
    await t.drag(find.byType(Slider), const Offset(900, 0));
  }),
  FigureScenario('pour_mid', () => Builder(builder: kFiguresU4to7['u06.l2#2']!), act: (t) => t.drag(find.byType(Slider), const Offset(400, 0))),
  FigureScenario('pour_full', () => Builder(builder: kFiguresU4to7['u06.l2#2']!), act: (t) => t.drag(find.byType(Slider), const Offset(900, 0))),
  FigureScenario('bottle_full', () => Builder(builder: kFiguresU4to7['u06.l2#5']!), act: (t) => t.drag(find.byType(Slider), const Offset(900, 0))),
  for (final i in [1, 2, 3])
    FigureScenario('ext_$i', () => Builder(builder: kFiguresU4to7['u07.l1#3']!), act: (t) => _tap(t, 'ext-m-$i')),
  FigureScenario('burn_hot', () => Builder(builder: kFiguresU4to7['u07.l1#2']!), act: (t) => _tap(t, 'burn-hot-1')),
  FigureScenario('burn_hot_o2', () => Builder(builder: kFiguresU4to7['u07.l1#2']!), act: (t) async {
    await _tap(t, 'burn-hot-1');
    await _tap(t, 'burn-o2-1');
  }),
  FigureScenario('gas_down', () => Builder(builder: kFiguresU4to7['u06.l3#3']!), act: (t) => _tap(t, 'gas-col-1')),
  FigureScenario('gas_water', () => Builder(builder: kFiguresU4to7['u06.l3#3']!), act: (t) => _tap(t, 'gas-col-2')),
  FigureScenario('gas_h2', () => Builder(builder: kFiguresU4to7['u06.l3#5']!), act: (t) => _tap(t, 'gas-gas-3')),
  FigureScenario('gas_kmno4', () => Builder(builder: kFiguresU4to7['u06.l3#5']!), act: (t) => _tap(t, 'gas-gas-2')),
  FigureScenario('gas_funnel_above', () => Builder(builder: kFiguresU4to7['u06.a3#2']!), act: (t) => _tap(t, 'gas-funnel-1')),
  FigureScenario('gas_test', () => Builder(builder: kFiguresU4to7['u06.l3#4']!), act: (t) => _tap(t, 'gas-test-1')),
  FigureScenario('eq_water_wrong', () => Builder(builder: kFiguresU4to7['u05.l2#3']!)),
  FigureScenario('eq_water_ok', () => Builder(builder: kFiguresU4to7['u05.l2#3']!), act: (t) async {
    await _tap(t, 'eq-plus-0');
    await _tap(t, 'eq-plus-2');
  }),
  FigureScenario('eq_p_step3', () => Builder(builder: kFiguresU4to7['u05.l2#8']!), act: (t) => _tap(t, 'eq-preset-2')),
  FigureScenario('eq_perox_step3', () => Builder(builder: kFiguresU4to7['u05.l2#7']!), act: (t) => _tap(t, 'eq-preset-2')),
  FigureScenario('eqm_mass', () => Builder(builder: kFiguresU4to7['u05.l2#4']!), act: (t) => _tap(t, 'eqm-2')),
  FigureScenario('eqm_count', () => Builder(builder: kFiguresU4to7['u05.l2#4']!), act: (t) => _tap(t, 'eqm-1')),
  FigureScenario('ratio_ans', () => Builder(builder: kFiguresU4to7['u05.l2#5']!), act: (t) => _tap(t, 'ratio-step-4')),
  FigureScenario('eqp_kmno4_gas', () => Builder(builder: kFiguresU4to7['u05.l2#2']!), act: (t) async {
    await _tap(t, 'eqp-ex-1');
    await _tap(t, 'eqp-chip-4');
  }),
  FigureScenario('eqp_cond', () => Builder(builder: kFiguresU4to7['u05.l2#2']!), act: (t) => _tap(t, 'eqp-chip-3')),
  for (final i in [1, 2])
    FigureScenario(
      'rea_h2burn_$i',
      () => Builder(builder: kFiguresU4to7['u05.l1#3']!),
      act: (t) => _tap(t, 'rea-stage-$i'),
    ),
  for (final c in [caseCarbonate, caseMagnesium, caseCopper, caseIronNail]) ...[
    FigureScenario('bal_${c.id}_before', () => BalanceFigure(kase: c)),
    FigureScenario(
      'bal_${c.id}_after_open',
      () => BalanceFigure(kase: c),
      act: (t) async {
        await _tap(t, 'bal-step-1');
        if (c.hasGas || c.usesAir) await _tap(t, 'bal-seal-0');
      },
    ),
    if (c.hasGas || c.usesAir)
      FigureScenario(
        'bal_${c.id}_after_sealed',
        () => BalanceFigure(kase: c),
        act: (t) async {
          await _tap(t, 'bal-step-1');
          await _tap(t, 'bal-seal-1');
        },
      ),
  ],
];
