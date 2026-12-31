import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/unit_summary.dart';
import 'package:lelexue_english/ui/unit_list_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

// EN-T-286：学科页单元目录改用共通 v2 UnitTile（视觉 v2 §5.3）。
UnitSummary _s(int e, int t, int w, bool c) => UnitSummary(
  starsEarned: e,
  starsTotal: t,
  wordsLearned: w,
  wordsTotal: 10,
  missedLeft: 0,
  complete: c,
);

void main() {
  test('单元状态与星级折算', () {
    expect(unitStatusOf(null), UnitStatus.notStarted);
    expect(unitStatusOf(_s(0, 30, 0, false)), UnitStatus.notStarted);
    expect(unitStatusOf(_s(2, 30, 0, false)), UnitStatus.inProgress);
    expect(unitStatusOf(_s(30, 30, 10, true)), UnitStatus.done);
    expect(unitStarsOf(_s(15, 30, 0, false)), 2);
    expect(unitStarsOf(_s(0, 0, 0, false)), 0);
  });

  testWidgets('单元目录显示 v2 单元卡，不再是默认列表项', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const MaterialApp(home: UnitListPage()));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(UnitTile), findsWidgets);
    expect(find.byType(ListTile), findsNothing);
    // 学科页顶部是 v2 横幅与继续学习入口（进度读取走真实异步，轮询等待）。
    for (
      var i = 0;
      i < 100 && find.byType(SceneBanner).evaluate().isEmpty;
      i++
    ) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(SceneBanner), findsOneWidget);
    expect(find.byKey(const Key('english-continue')), findsOneWidget);
  });
}
