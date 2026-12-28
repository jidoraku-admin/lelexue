import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/core/uniform_motion.dart';
import 'package:lelexue_physics/entry.dart';
import 'package:lelexue_physics/p3_uniform_page.dart';
import 'package:lelexue_physics/p4_frame_page.dart';

import 'support/ch01_fixture.dart';

import 'package:shared/widgets/widgets.dart' show LxButton;
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';

Widget _app() => MaterialApp(
  home: buildSubjectEntry(
    userId: UserId('test-student'),
    subject: SubjectCode.physics,
    onExit: () {},
  ),
);

void main() {
  testWidgets('入口中 P3、P4 在前一关通过前锁定', (tester) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_app());
    final p3 = tester.widget<LxButton>(
      find.ancestor(
        of: find.textContaining('判断匀速与变速'),
        matching: find.byType(LxButton),
      ),
    );
    expect(p3.onPressed, isNull);
    final p4 = tester.widget<LxButton>(
      find.ancestor(
        of: find.textContaining('选择参照物'),
        matching: find.byType(LxButton),
      ),
    );
    expect(p4.onPressed, isNull);
  });

  testWidgets('P3、P4 页面可单独渲染', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: P3UniformPage(
          questions: p3UniformQuestions,
          source: p3PageSource,
        ),
      ),
    );
    expect(find.byType(P3UniformPage), findsOneWidget);
    await tester.pumpWidget(
      MaterialApp(
        home: P4FramePage(questions: p4FrameQuestions, source: p4PageSource),
      ),
    );
    expect(find.byType(P4FramePage), findsOneWidget);
  });

  testWidgets('P3 第 1 题选对为匀速，给出正确反馈并进入下一题', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: P3UniformPage(
          questions: p3UniformQuestions,
          source: p3PageSource,
        ),
      ),
    );
    expect(find.textContaining('第 1 / 5 题'), findsOneWidget);

    // 第 1 题数据每段 150 m，答案为匀速
    expect(p3UniformQuestions.first.answer, MotionKind.uniform);
    for (var i = 1; i < 4; i++) {
      await tester.ensureVisible(find.byKey(Key('p3-seg-$i')));
      await tester.tap(find.byKey(Key('p3-seg-$i')));
      await tester.pump();
    }
    await tester.ensureVisible(find.byKey(const Key('p3-uniform')));
    await tester.tap(find.byKey(const Key('p3-uniform')));
    await tester.pump();
    expect(find.textContaining('回答正确'), findsOneWidget);

    await tester.ensureVisible(find.text('下一题'));
    await tester.tap(find.text('下一题'));
    await tester.pump();
    expect(find.textContaining('第 2 / 5 题'), findsOneWidget);
  });

  testWidgets('P3 选错给出提示，且只能作答一次', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: P3UniformPage(
          questions: p3UniformQuestions,
          source: p3PageSource,
        ),
      ),
    );
    for (var i = 1; i < 4; i++) {
      await tester.ensureVisible(find.byKey(Key('p3-seg-$i')));
      await tester.tap(find.byKey(Key('p3-seg-$i')));
      await tester.pump();
    }
    await tester.ensureVisible(find.byKey(const Key('p3-variable')));
    await tester.tap(find.byKey(const Key('p3-variable')));
    await tester.pump();
    expect(find.textContaining('你觉得是哪里不一样'), findsOneWidget);

    await tester.tap(find.byKey(const Key('p3-uniform')), warnIfMissed: false);
    await tester.pump();
    expect(find.textContaining('回答正确'), findsNothing);
    expect(find.text('下一题'), findsOneWidget);
  });

  testWidgets('P4 选对参照物给出正确反馈', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: P4FramePage(questions: p4FrameQuestions, source: p4PageSource),
      ),
    );
    expect(find.textContaining('第 1 / 5 题'), findsOneWidget);

    await tester.tap(
      find.byKey(Key('p4-option-${p4FrameQuestions.first.correctIndex}')),
    );
    await tester.pump();
    expect(find.textContaining('回答正确'), findsOneWidget);
  });

  testWidgets('P4 选错给出提示', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: P4FramePage(questions: p4FrameQuestions, source: p4PageSource),
      ),
    );
    final wrong = [
      for (var i = 0; i < p4FrameQuestions.first.options.length; i++)
        if (i != p4FrameQuestions.first.correctIndex) i,
    ].first;
    await tester.tap(find.byKey(Key('p4-option-$wrong')));
    await tester.pump();
    expect(find.textContaining('你觉得是哪里不一样'), findsOneWidget);
  });
}
