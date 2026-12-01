import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lelexue_physics/entry.dart';
import 'package:lelexue_physics/p2_speed_page.dart';
import 'package:lelexue_physics/p3_uniform_page.dart';
import 'package:lelexue_physics/progress/chapter_one_progress.dart';
import 'package:shared/core/core.dart';

Widget _app({
  required VoidCallback onExit,
  ChapterOneProgress progress = const ChapterOneProgress(),
}) => MaterialApp(
  home: PhysicsEntry(
    userId: UserId('test-student'),
    onExit: onExit,
    initialProgress: progress,
  ),
);

void main() {
  testWidgets('P2 在 P1 通关前锁定，点击不会进入', (tester) async {
    await tester.pumpWidget(_app(onExit: () {}));
    expect(find.byIcon(Icons.lock), findsNWidgets(3));

    await tester.tap(find.text('P2 测量小车的平均速度'));
    await tester.pumpAndSettle();
    expect(find.byType(P2SpeedPage), findsNothing);
  });

  testWidgets('从入口进入 P2 并答对第一题', (tester) async {
    await tester.pumpWidget(
      _app(
        onExit: () {},
        progress: const ChapterOneProgress(passed: {'P1'}),
      ),
    );

    await tester.tap(find.text('P2 测量小车的平均速度'));
    await tester.pumpAndSettle();
    expect(find.textContaining('第 1 / 5 题'), findsOneWidget);

    // 第 1 题：5 m / 10 s = 0.5 m/s
    await tester.enterText(find.byKey(const Key('p2-answer')), '0.5 m/s');
    await tester.tap(find.text('确认'));
    await tester.pump();
    expect(find.textContaining('回答正确'), findsOneWidget);

    await tester.tap(find.text('下一题'));
    await tester.pump();
    expect(find.textContaining('第 2 / 5 题'), findsOneWidget);
  });

  testWidgets('P2 漏写单位时提示，不进入下一题', (tester) async {
    await tester.pumpWidget(
      _app(
        onExit: () {},
        progress: const ChapterOneProgress(passed: {'P1'}),
      ),
    );
    await tester.tap(find.text('P2 测量小车的平均速度'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('p2-answer')), '0.5');
    await tester.tap(find.text('确认'));
    await tester.pump();
    expect(find.textContaining('别忘了写单位'), findsOneWidget);
    expect(find.text('下一题'), findsOneWidget);
  });

  testWidgets('从入口进入 P1 首关', (tester) async {
    await tester.pumpWidget(_app(onExit: () {}));
    await tester.tap(find.text('P1 赛道测速：刻度尺读数'));
    await tester.pumpAndSettle();
    expect(find.textContaining('第 1 / 5 题'), findsOneWidget);
  });

  testWidgets('完成 P2 全部题目后点「完成本关」，返回入口并解锁 P3', (tester) async {
    await tester.pumpWidget(
      _app(
        onExit: () {},
        progress: const ChapterOneProgress(passed: {'P1'}),
      ),
    );
    await tester.tap(find.text('P2 测量小车的平均速度'));
    await tester.pumpAndSettle();

    // 五题标准答案：0.5、0.3、0.2、0.5、12.5 m/s
    const answers = ['0.5 m/s', '0.3 m/s', '0.2 m/s', '0.5 m/s', '12.5 m/s'];
    for (var i = 0; i < answers.length; i++) {
      await tester.enterText(find.byKey(const Key('p2-answer')), answers[i]);
      await tester.tap(find.text('确认'));
      await tester.pump();
      await tester.tap(find.text('下一题'));
      await tester.pump();
    }
    expect(find.textContaining('本关结束：答对 5 / 5'), findsOneWidget);

    await tester.tap(find.byKey(const Key('p2-finish')));
    await tester.pumpAndSettle();
    expect(find.byType(PhysicsEntry), findsOneWidget);
    // P1（种子）与 P2 均已通关，各有一个勾。
    expect(find.byIcon(Icons.check_circle), findsNWidgets(2));

    await tester.tap(find.text('P3 判断匀速与变速'));
    await tester.pumpAndSettle();
    expect(find.byType(P3UniformPage), findsOneWidget);
  });

  testWidgets('点返回调用 onExit', (tester) async {
    var exited = false;
    await tester.pumpWidget(_app(onExit: () => exited = true));
    await tester.tap(find.byIcon(Icons.arrow_back));
    expect(exited, isTrue);
  });
}
