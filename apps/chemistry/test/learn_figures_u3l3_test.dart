// 第三单元课题3 的两张图：周期表外形与地壳含量名次。
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/slices/learn/figures/figures_u1_3.dart';
import 'package:lelexue_chemistry/slices/learn/figures/u03/fig_u03_l3_crust.dart';
import 'package:lelexue_chemistry/slices/learn/figures/u03/fig_u03_l3_periodic.dart';

void main() {
  test('周期表外形：7 个周期、18 个纵行；第 8、9、10 纵行在第 4～7 周期都有格', () {
    var total = 0;
    for (var p = 1; p <= 7; p++) {
      for (var c = 1; c <= 18; c++) {
        if (periodicHasCell(p, c)) total++;
      }
    }
    expect(periodicHasCell(1, 2), isFalse);
    expect(periodicHasCell(2, 5), isFalse);
    expect(periodicHasCell(4, 9), isTrue);
    expect(periodicHasCell(7, 18), isTrue);
    expect(total, 2 + 8 + 8 + 18 * 4);
  });

  test('示意元素的位置落在周期表的格子里，原子序数与课本一致', () {
    final z = {for (final e in kPeriodicPick) e.sym: e.z};
    expect(z, {'H': 1, 'C': 6, 'O': 8, 'Na': 11, 'Cl': 17, 'Ca': 20});
    for (final e in kPeriodicPick) {
      expect(periodicHasCell(e.period, e.col), isTrue, reason: e.sym);
    }
  });

  test('地壳含量前四位依次为氧、硅、铝、铁，并登记在第 5、6 屏', () {
    expect([for (final e in kCrustTop4) e.$1], ['氧', '硅', '铝', '铁']);
    expect(kFiguresU1to3.containsKey('u03.l3#5'), isTrue);
    expect(kFiguresU1to3.containsKey('u03.l3#6'), isTrue);
  });

  testWidgets('周期表：点元素，说明里的原子序数跟着变', (t) async {
    t.view.physicalSize = const Size(420, 420);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      const MaterialApp(home: Scaffold(body: PeriodicTableFigure())),
    );
    expect(find.textContaining('原子序数 6'), findsOneWidget);
    await t.tap(find.text('钙 Ca'));
    await t.pump();
    expect(find.textContaining('原子序数 20'), findsOneWidget);
  });

  testWidgets('地壳含量：点选某个元素显示名次', (t) async {
    t.view.physicalSize = const Size(420, 420);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      const MaterialApp(home: Scaffold(body: CrustRankFigure())),
    );
    expect(find.textContaining('含量最多的元素是氧'), findsOneWidget);
    await t.tap(find.text('铝 Al'));
    await t.pump();
    expect(find.textContaining('第 3 名：铝'), findsOneWidget);
  });
}
