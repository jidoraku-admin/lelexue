// 第三批配图：元素符号配对。
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/slices/learn/figures/figures_u1_3.dart';
import 'package:lelexue_chemistry/slices/learn/figures/u03/fig_u03_l3_symbols.dart';

void main() {
  test('17 个元素与课本表 3-3 一致，配对判定', () {
    expect(kElementPairs.length, 17);
    expect(elementMatches('钙', 'Ca'), isTrue);
    expect(elementMatches('钙', 'C'), isFalse);
    expect(elementMatches('铁', 'Fe'), isTrue);
    expect(kFiguresU1to3.containsKey('u03.l3#4'), isTrue);
  });

  testWidgets('点名称再点符号：配对对了变绿，错了提示，全配完出现换一组', (t) async {
    t.view.physicalSize = const Size(420, 420);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      const MaterialApp(home: Scaffold(body: ElementSymbolFigure())),
    );
    // 先点符号没选名称：提示
    await t.tap(find.byKey(const Key('el-sym-H')));
    await t.pump();
    expect(find.textContaining('先点左边'), findsOneWidget);
    // 第一组：氢氦碳氮氧钠
    for (final p in kElementPairs.take(6)) {
      await t.tap(find.byKey(Key('el-name-${p.$1}')));
      await t.pump();
      // 故意先点错一次
      final wrong = kElementPairs.take(6).firstWhere((q) => q.$2 != p.$2).$2;
      await t.tap(find.byKey(Key('el-sym-$wrong')));
      await t.pump();
      expect(find.textContaining('不对'), findsOneWidget);
      await t.tap(find.byKey(Key('el-sym-${p.$2}')));
      await t.pump();
      expect(
        find.textContaining(p == kElementPairs[5] ? '配完了' : '对了'),
        findsOneWidget,
      );
    }
    expect(find.byKey(const Key('el-next')), findsOneWidget);
    await t.tap(find.byKey(const Key('el-next')));
    await t.pump();
    expect(find.byKey(const Key('el-name-镁')), findsOneWidget);
  });
}
