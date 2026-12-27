import 'package:flutter/services.dart' show CachingAssetBundle, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/ui/game_hub_page.dart';
import 'package:material_ui/material_ui.dart';

// EN-T-660：本机不能给整句跟读打分时，「整句跟读」不再出现在游戏列表里（移出游戏，不算合格）；
// 开口读的练习留在课内学页的跟读（听示范、自己读、不判对错）。
void main() {
  setUp(() => (rootBundle as CachingAssetBundle).clear());

  testWidgets('测试环境没有本机评分：游戏大厅没有整句跟读（课内学页的跟读不受影响）', (tester) async {
    tester.view.physicalSize = const Size(390, 6000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(
        home: GameHubPage(assetPath: 'assets/data/pep/unit1.json'),
      ),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 500)),
    );
    await tester.pumpAndSettle();
    expect(find.text('整句跟读', skipOffstage: false), findsNothing);
    expect(find.text('机关门', skipOffstage: false), findsOneWidget);
  });
}
