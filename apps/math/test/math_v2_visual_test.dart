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
}
