import 'package:flutter_test/flutter_test.dart';

import 'toc_fixture.dart';

import 'package:lelexue_chinese/data/unit_loader.dart';
import 'package:lelexue_chinese/entry.dart';
import 'package:lelexue_chinese/ui/growth_panel.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/subject_code.dart';
import 'package:shared/core/user_id.dart';
import 'package:shared/widgets/widgets.dart';

// CH-IN-1：成长面板从入口（buildSubjectEntry）可达。使用真实资源加载。
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('入口页显示成长面板，零经验为 Lv.1', (tester) async {
    await tester.binding.setSurfaceSize(const Size(900, 2400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        home: buildSubjectEntry(
          tocLoader: testTocLoader,
          userId: UserId('s-gp'),
          subject: SubjectCode.chinese,
          onExit: () {},
          loader: () => loadUnitData(1),
        ),
      ),
    );
    await tester.pumpAndSettle();
    // 真实资源读取不走假时钟：给它一点真实时间，再继续排帧（题库加了知识点字段后文件更大，时序更紧）。
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 800)),
    );
    await tester.pumpAndSettle();
    // 进度卡在页面最底（共用单元页的 footer），先滚到。
    await tester.scrollUntilVisible(
      find.byType(GrowthPanel),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.byType(GrowthPanel), findsOneWidget);
    expect(tester.widget<LevelBadge>(find.byType(LevelBadge)).level, 1);
  });
}
