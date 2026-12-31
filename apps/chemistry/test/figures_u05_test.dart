// 第五单元学页配图：质量守恒演示的数量关系、原子重新组合的守恒、配图能构造并可点按。
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/slices/learn/figures/figures_u4_7.dart';
import 'package:lelexue_chemistry/slices/learn/figures/reactions.dart';
import 'package:lelexue_chemistry/slices/learn/figures/u05/balance_eq_model.dart';
import 'package:lelexue_chemistry/slices/learn/figures/u05/balance_model.dart';
import 'package:lelexue_chemistry/slices/learn/figures/u05/eq_quant_model.dart';

void main() {
  test('质量守恒演示：每个实验反应物总质量等于生成物总质量', () {
    for (final c in [caseCopper, caseIronNail, caseCarbonate, caseMagnesium]) {
      expect(c.balanced, isTrue, reason: c.id);
    }
  });

  test('密闭时示数不变；敞口时气体跑出示数变小、空气里的氧气进来示数变大', () {
    // 没有气体、也不用空气的实验：无论敞口还是密闭都不变。
    expect(caseIronNail.change(sealed: false), closeTo(0, 1e-9));
    expect(caseIronNail.change(sealed: true), closeTo(0, 1e-9));
    // 实验 5-1：敞口少了 4.4（二氧化碳），密闭不变。
    expect(caseCarbonate.change(sealed: false), closeTo(-4.4, 1e-9));
    expect(caseCarbonate.change(sealed: true), closeTo(0, 1e-9));
    // 实验 5-2、铜粉：敞口多了参加反应的氧气，密闭不变。
    expect(caseMagnesium.change(sealed: false), closeTo(1.6, 1e-9));
    expect(caseMagnesium.change(sealed: true), closeTo(0, 1e-9));
    expect(caseCopper.change(sealed: false), closeTo(1.6, 1e-9));
    expect(caseCopper.change(sealed: true), closeTo(0, 1e-9));
    // 敞口少掉的质量恰好等于气体产物，多出的恰好等于空气里的反应物。
    expect(
      -caseCarbonate.change(sealed: false),
      closeTo(caseCarbonate.products.firstWhere((p) => p.gas).mass, 1e-9),
    );
  });

  test('原子重新组合：每个阶段原子种类和个数都相同', () {
    for (final s in [h2BurnSpec(), waterSplitSpec()]) {
      final first = s.countsAt(0);
      expect(first, {'H': 4, 'O': 2}, reason: s.title);
      for (var i = 1; i < s.stages.length; i++) {
        expect(s.countsAt(i), first, reason: '${s.title} 阶段 $i');
      }
      expect(s.atoms.length, 6);
      for (final a in s.atoms) {
        expect(a.positions.length, s.stages.length);
      }
    }
  });

  test('方程式配平：课本答案配平，起始系数不配平；最小公倍数法四步与课本一致', () {
    for (final e in [eqWater, eqPeroxide, eqPhosphorus]) {
      expect(e.balanced(e.answer), isTrue, reason: e.title);
      expect(e.balanced(e.start), isFalse, reason: e.title);
    }
    expect(eqWater.answer, [2, 1, 2]);
    expect(eqPeroxide.answer, [2, 2, 1]);
    expect(eqPhosphorus.answer, [4, 5, 2]);
    // 磷+氧：氧原子左 2、右 5，最小公倍数 10；配氧后氧相等、磷还不等；配磷后全等。
    final p = eqPhosphorus;
    expect(p.count([1, 1, 1], 'O', product: false), 2);
    expect(p.count([1, 1, 1], 'O', product: true), 5);
    expect(p.unbalanced(p.presets[1].coefs), ['P']);
    expect(p.count(p.presets[1].coefs, 'O', product: false), 10);
    expect(p.count(p.presets[1].coefs, 'O', product: true), 10);
    expect(p.balanced(p.presets[2].coefs), isTrue);
    expect(p.presets[3].coefs, p.answer);
    // 水：把 H₂O 改成 H₂O₂ 不是改系数；改系数只能 2:1:2 才平。
    var n = 0;
    for (var a = 1; a <= 6; a++) {
      for (var b = 1; b <= 6; b++) {
        for (var c = 1; c <= 6; c++) {
          if (eqWater.balanced([a, b, c])) n++;
        }
      }
    }
    expect(n, 3); // 2:1:2、4:2:4、6:3:6，最简是 2:1:2
  });

  test('方程式里的量：质量份数等于计量数乘相对分子质量，两边相等', () {
    expect(quantH2Burn.species.map((s) => s.share), [4, 32, 36]);
    expect(quantH2Burn.conserved, isTrue);
    expect(quantLimestone.species.map((s) => s.mr), [100, 56, 44]);
    expect(quantLimestone.conserved, isTrue);
    expect(quantLimestone.massOf(1, 0, 10), closeTo(5.6, 1e-9));
    for (var m = 5; m <= 20; m++) {
      final x = quantLimestone.massOf(1, 0, m.toDouble());
      final y = quantLimestone.massOf(2, 0, m.toDouble());
      expect(x + y, closeTo(m, 1e-9));
    }
  });

  testWidgets('登记的第五单元配图都能画出来，质量守恒图可切换前后与敞口密闭', (tester) async {
    tester.view.physicalSize = const Size(900, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    for (final k in kFiguresU4to7.keys.where((k) => k.startsWith('u05.l1#'))) {
      late BuildContext ctx;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: Builder(
                builder: (c) {
                  ctx = c;
                  return kFiguresU4to7[k]!(ctx);
                },
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));
      expect(tester.takeException(), isNull, reason: k);
    }
    // 实验 5-1：先看反应后（敞口，少了 4.4），再切密闭（不变）。
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: Builder(builder: kFiguresU4to7['u05.l1#6']!),
          ),
        ),
      ),
    );
    expect(find.textContaining('少了 4.4'), findsOneWidget);
    await tester.tap(find.byKey(const Key('bal-seal-1')));
    await tester.pump();
    expect(find.textContaining('没变'), findsOneWidget);
    await tester.tap(find.byKey(const Key('bal-step-0')));
    await tester.pump();
    expect(find.textContaining('反应前示数 100.6'), findsOneWidget);
  });

  testWidgets('方程式组成图：切到高锰酸钾，说明「↑」只标在生成物的气体上', (t) async {
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 900,
            height: 700,
            child: Builder(builder: kFiguresU4to7['u05.l2#2']!),
          ),
        ),
      ),
    );
    await t.tap(find.byKey(const ValueKey('eqp-ex-1')));
    await t.pump();
    await t.tap(find.byKey(const ValueKey('eqp-chip-4')));
    await t.pump();
    expect(find.textContaining('反应物里没有气体'), findsOneWidget);
    expect(find.text('K₂MnO₄ + MnO₂ + O₂'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('eqp-ex-0')));
    await t.pump();
    expect(find.text('2H₂O + O₂'), findsOneWidget);
  });
}
