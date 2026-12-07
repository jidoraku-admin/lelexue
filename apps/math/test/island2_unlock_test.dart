import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/unlock/island2_unlock.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('镜号按分镜时间边界划分，字幕取自解锁表等级', () {
    expect(island2UnlockShot(0), 0);
    expect(island2UnlockShot(1.9 / 8), 0);
    expect(island2UnlockShot(2.1 / 8), 1);
    expect(island2UnlockShot(4.1 / 8), 2);
    expect(island2UnlockShot(6.6 / 8), 3);
    expect(island2UnlockCaption(1, 5), '升到 5 级，新岛屿开放');
    expect(island2UnlockCaption(3, 2), isNull);
  });

  testWidgets('播放 8 秒，字幕依镜切换，播完回调一次', (tester) async {
    var done = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Island2UnlockPage(neededLevel: 2, onDone: () => done++),
      ),
    );
    expect(find.text('第 2 岛：混合运算'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 2500));
    expect(find.text('升到 2 级，新岛屿开放'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('去看看吧'), findsOneWidget);
    await tester.pump(const Duration(seconds: 4));
    expect(done, 1);
  });

  testWidgets('跳过立即结束且只回调一次', (tester) async {
    var done = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Island2UnlockPage(neededLevel: 2, onDone: () => done++),
      ),
    );
    await tester.tap(find.byKey(const Key('island2-unlock-skip')));
    expect(done, 1);
    await tester.pump(const Duration(seconds: 9));
    expect(done, 1);
  });

  testWidgets('减少动态效果：静态画面，不自动结束，点击继续', (tester) async {
    var done = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: Island2UnlockPage(neededLevel: 2, onDone: () => done++),
        ),
      ),
    );
    expect(find.text(island2UnlockStaticCaption), findsOneWidget);
    await tester.pump(const Duration(seconds: 10));
    expect(done, 0);
    await tester.tap(find.byKey(const Key('island2-unlock-tap')));
    expect(done, 1);
  });
}
