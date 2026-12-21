import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/entry.dart';
import 'package:lelexue_math/unlock/island1_intro.dart';
import 'package:lelexue_math/xp/xp_effects.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/widgets/widgets.dart' show LxColors;

void main() {
  test('经验进度取当前等级内比例', () {
    expect(xpProgress(0, 50), 0);
    expect(xpProgress(20, 50), closeTo(0.4, 1e-9));
    expect(xpProgress(50, 50), 0);
  });

  test('星点出现间隔不小于 0.35 秒（0043）', () {
    for (var i = 1; i < 6; i++) {
      expect(
        LevelUpPainter.starAppear(i) - LevelUpPainter.starAppear(i - 1),
        greaterThanOrEqualTo(0.35 - 1e-9),
      );
    }
    expect(LevelUpPainter.starAppear(5), lessThan(4));
  });

  test('服务已登记经验与升级特效键', () {
    final s = buildMathAnimationService();
    s.create(xpGainKey).dispose();
    s.create(levelUpKey).dispose();
  });

  testWidgets('获得经验飘字显示实际发放量，播完回调一次且不拦截点击', (tester) async {
    var done = 0;
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Stack(
          children: [
            Center(
              child: ElevatedButton(
                onPressed: () => taps++,
                child: const Text('答题'),
              ),
            ),
            XpGainEffect(gained: 20, onDone: () => done++),
          ],
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('+20 经验'), findsOneWidget);
    await tester.tap(find.text('答题'));
    expect(taps, 1);
    await tester.pump(const Duration(seconds: 2));
    expect(done, 1);
  });

  testWidgets('升级特效：字幕依次为升到 N 级、继续加油，播完回调一次', (tester) async {
    var done = 0;
    await tester.pumpWidget(
      MaterialApp(home: LevelUpPage(level: 2, onDone: () => done++)),
    );
    await tester.pump(const Duration(milliseconds: 1500));
    expect(find.text('升到 2 级'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 1500));
    expect(find.text(levelUpCaption), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    expect(done, 1);
  });

  testWidgets('升级特效可跳过且只回调一次', (tester) async {
    var done = 0;
    await tester.pumpWidget(
      MaterialApp(home: LevelUpPage(level: 3, onDone: () => done++)),
    );
    await tester.tap(find.byKey(const Key('levelup-skip')));
    expect(done, 1);
    await tester.pump(const Duration(seconds: 5));
    expect(done, 1);
  });

  testWidgets('减少动态效果时升级特效静态显示字幕', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: LevelUpPage(level: 2, onDone: () {}),
        ),
      ),
    );
    await tester.pump();
    expect(find.text(levelUpCaption), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('入口页显示经验条', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: MathEntry(userId: UserId('dev-test'), onExit: () {}),
      ),
    );
    expect(find.byKey(const Key('math-xp-bar')), findsOneWidget);
    final bar = tester.widget<LinearProgressIndicator>(
      find.byKey(const Key('math-xp-bar')),
    );
    expect(bar.color, LxColors.subjectColor('math'));
    expect(bar.backgroundColor, LxColors.subjectTint('math'));
  });
}
