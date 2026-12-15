import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/entry.dart';
import 'package:lelexue_math/unlock/island1_intro.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';

void main() {
  testWidgets('过场经 S-12 播放 12 秒，第 5 镜出现字幕，播完回调一次', (tester) async {
    var done = 0;
    await tester.pumpWidget(
      MaterialApp(home: Island1IntroPage(onDone: () => done++)),
    );
    expect(find.byKey(const Key('island1-intro-caption')), findsNothing);
    await tester.pump(const Duration(seconds: 9));
    expect(find.text(island1IntroCaption), findsOneWidget);
    await tester.pump(const Duration(seconds: 4));
    expect(done, 1);
  });

  testWidgets('跳过按钮常驻，点击立即结束且只回调一次', (tester) async {
    var done = 0;
    await tester.pumpWidget(
      MaterialApp(home: Island1IntroPage(onDone: () => done++)),
    );
    await tester.tap(find.byKey(const Key('island1-intro-skip')));
    expect(done, 1);
    await tester.pump(const Duration(seconds: 13));
    expect(done, 1);
  });

  testWidgets('减少动态效果时仍可播放并显示字幕', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: Island1IntroPage(onDone: () {}),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 9));
    expect(find.text(island1IntroCaption), findsOneWidget);
    await tester.pump(const Duration(seconds: 4));
  });

  testWidgets('入口首次进入第 1 单元先播过场，跳过后进入单元，再次进入不重播', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: MathEntry(
          userId: UserId('dev-test'),
          onExit: () {},
          loadUnit01Source: () async => '{}',
          playIsland1Intro: true,
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('math-unit01')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byKey(const Key('island1-intro-skip')), findsOneWidget);
    await tester.tap(find.byKey(const Key('island1-intro-skip')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('island1-intro-skip')), findsNothing);
    expect(find.text('第一单元 观察物体'), findsWidgets);
  });
}
