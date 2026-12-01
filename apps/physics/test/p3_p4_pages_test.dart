import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/core/uniform_motion.dart';
import 'package:lelexue_physics/entry.dart';
import 'package:lelexue_physics/p3_uniform_page.dart';
import 'package:lelexue_physics/p3_uniform_questions.dart';
import 'package:lelexue_physics/p4_frame_page.dart';
import 'package:lelexue_physics/p4_frame_questions.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';

Widget _app({Set<String> initialPassed = const {}}) => MaterialApp(
  home: buildSubjectEntryForTest(
    userId: UserId('test-student'),
    subject: SubjectCode.physics,
    onExit: () {},
    initialPassed: initialPassed,
  ),
);

void main() {
  testWidgets('按闯关顺序进入 P3 与 P4', (tester) async {
    await tester.pumpWidget(_app(initialPassed: {'p1', 'p2'}));
    await tester.tap(find.text('P3 判断匀速与变速'));
    await tester.pumpAndSettle();
    expect(find.byType(P3UniformPage), findsOneWidget);
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();

    // P3 未通关前，P4 不可进入
    final p4 = tester.widget<ElevatedButton>(
      find.ancestor(
        of: find.text('P4 选择参照物'),
        matching: find.byType(ElevatedButton),
      ),
    );
    expect(p4.onPressed, isNull);
  });

  testWidgets('答完 P3 全部题目并点「完成本关」，返回入口后解锁 P4', (tester) async {
    await tester.pumpWidget(_app(initialPassed: {'p1', 'p2'}));
    await tester.tap(find.text('P3 判断匀速与变速'));
    await tester.pumpAndSettle();

    for (final q in p3UniformQuestions) {
      final key = q.answer == MotionKind.uniform
          ? const Key('p3-uniform')
          : const Key('p3-variable');
      await tester.tap(find.byKey(key));
      await tester.pump();
      await tester.tap(find.text('下一题'));
      await tester.pump();
    }
    await tester.tap(find.text('完成本关'));
    await tester.pumpAndSettle();

    expect(find.byType(P3UniformPage), findsNothing);
    expect(find.text('已通关'), findsNWidgets(3)); // P1、P2、P3
    final p4 = tester.widget<ElevatedButton>(
      find.ancestor(
        of: find.text('P4 选择参照物'),
        matching: find.byType(ElevatedButton),
      ),
    );
    expect(p4.onPressed, isNotNull);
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

  testWidgets('独立运行时总结页不显示「完成本关」', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: P3UniformPage(questions: p3UniformQuestions.take(1).toList()),
      ),
    );
    await tester.tap(find.byKey(const Key('p3-uniform')));
    await tester.pump();
    await tester.tap(find.text('下一题'));
    await tester.pump();
    expect(find.textContaining('本关结束'), findsOneWidget);
    expect(find.text('完成本关'), findsNothing);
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

  testWidgets('P4 全部通关后入口显示徽章', (tester) async {
    await tester.pumpWidget(_app(initialPassed: {'p1', 'p2', 'p3'}));
    await tester.tap(find.text('P4 选择参照物'));
    await tester.pumpAndSettle();

    for (var i = 0; i < p4FrameQuestions.length; i++) {
      await tester.tap(
        find.byKey(Key('p4-option-${p4FrameQuestions[i].correctIndex}')),
      );
      await tester.pump();
      await tester.tap(find.text('下一题'));
      await tester.pump();
    }
    await tester.tap(find.text('完成本关'));
    await tester.pumpAndSettle();
    expect(find.text('获得徽章：机械运动观测区'), findsOneWidget);
  });
}
