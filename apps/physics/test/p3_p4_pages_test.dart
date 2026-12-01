import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/core/uniform_motion.dart';
import 'package:lelexue_physics/entry.dart';
import 'package:lelexue_physics/progress/chapter_one_progress.dart';
import 'package:lelexue_physics/p3_uniform_page.dart';
import 'package:lelexue_physics/p3_uniform_questions.dart';
import 'package:lelexue_physics/p4_frame_page.dart';
import 'package:lelexue_physics/p4_frame_questions.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';

Widget _app({Set<String> passed = const {}}) => MaterialApp(
  home: PhysicsEntry(
    userId: UserId('test-student'),
    onExit: () {},
    initialProgress: ChapterOneProgress(passed: passed),
  ),
);

void main() {
  testWidgets('入口可进入 P3；P4 在 P3 通关前不可进入', (tester) async {
    await tester.pumpWidget(_app(passed: {'P1', 'P2'}));
    await tester.tap(find.text('P3 判断匀速与变速'));
    await tester.pumpAndSettle();
    expect(find.byType(P3UniformPage), findsOneWidget);
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();

    await tester.tap(find.text('P4 选择参照物'));
    await tester.pumpAndSettle();
    expect(find.byType(P4FramePage), findsNothing);
  });

  testWidgets('P1–P3 通关后可进入 P4', (tester) async {
    await tester.pumpWidget(_app(passed: {'P1', 'P2', 'P3'}));
    await tester.tap(find.text('P4 选择参照物'));
    await tester.pumpAndSettle();
    expect(find.byType(P4FramePage), findsOneWidget);
  });

  testWidgets('P3 第 1 题选对为匀速，给出正确反馈并进入下一题', (tester) async {
    await tester.pumpWidget(MaterialApp(home: const P3UniformPage()));
    expect(find.textContaining('第 1 / 5 题'), findsOneWidget);

    // 第 1 题数据每段 150 m，答案为匀速
    expect(p3UniformQuestions.first.answer, MotionKind.uniform);
    await tester.tap(find.byKey(const Key('p3-uniform')));
    await tester.pump();
    expect(find.textContaining('回答正确'), findsOneWidget);

    await tester.tap(find.text('下一题'));
    await tester.pump();
    expect(find.textContaining('第 2 / 5 题'), findsOneWidget);
  });

  testWidgets('P3 选错给出提示，且只能作答一次', (tester) async {
    await tester.pumpWidget(MaterialApp(home: const P3UniformPage()));
    await tester.tap(find.byKey(const Key('p3-variable')));
    await tester.pump();
    expect(find.textContaining('你觉得是哪里不一样'), findsOneWidget);

    await tester.tap(find.byKey(const Key('p3-uniform')), warnIfMissed: false);
    await tester.pump();
    expect(find.textContaining('回答正确'), findsNothing);
    expect(find.text('下一题'), findsOneWidget);
  });

  testWidgets('P4 选对参照物给出正确反馈', (tester) async {
    await tester.pumpWidget(MaterialApp(home: const P4FramePage()));
    expect(find.textContaining('第 1 / 5 题'), findsOneWidget);

    await tester.tap(
      find.byKey(Key('p4-option-${p4FrameQuestions.first.correctIndex}')),
    );
    await tester.pump();
    expect(find.textContaining('回答正确'), findsOneWidget);
  });

  testWidgets('P4 选错给出提示', (tester) async {
    await tester.pumpWidget(MaterialApp(home: const P4FramePage()));
    final wrong = [
      for (var i = 0; i < p4FrameQuestions.first.options.length; i++)
        if (i != p4FrameQuestions.first.correctIndex) i,
    ].first;
    await tester.tap(find.byKey(Key('p4-option-$wrong')));
    await tester.pump();
    expect(find.textContaining('你觉得是哪里不一样'), findsOneWidget);
  });
}
