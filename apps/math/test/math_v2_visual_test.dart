// MA-50-b：数学页面视觉 v2（共通 LxCard 白卡，不再用 Material 默认描边 Card）。
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/layout/math_layout.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

void main() {
  testWidgets('MathEntryCard 用 LxCard，无 Material Card，窄屏 390 不溢出', (t) async {
    t.view.physicalSize = const Size(390, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        theme: LxTheme.theme(),
        home: Scaffold(
          body: ListView(
            children: [
              MathEntryCard(
                title: '第 1 课 从不同位置看物体',
                subtitle: '点开选择练习步骤',
                leading: Icons.menu_book,
                trailing: '★☆',
                onTap: () {},
              ),
              const MathEntryCard(
                title: '锁定课',
                leading: Icons.lock,
                locked: true,
              ),
            ],
          ),
        ),
      ),
    );
    expect(find.byType(LxCard), findsNWidgets(2));
    expect(find.byType(Card), findsNothing);
    expect(t.takeException(), isNull);
  });

  // MA-66：单元卡用自己的缩略图（SVG），缺图回退不抛异常；390 与 1280 都不溢出。
  for (final w in [390.0, 1280.0]) {
    testWidgets('MathEntryCard 带缩略图 $w 宽不溢出', (t) async {
      t.view.physicalSize = Size(w, 800);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(
        MaterialApp(
          theme: LxTheme.theme(),
          home: const Scaffold(
            body: MathContentWidth(
              child: MathEntryCard(
                title: '第一单元 观察物体',
                leading: Icons.menu_book,
                thumb: 'assets/pep/g3a/art/unit01.svg',
                thumbFallback: 'assets/pep/g3a/art/subject.svg',
              ),
            ),
          ),
        ),
      );
      await t.pump();
      expect(find.byKey(const Key('entry-thumb')), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }
}
