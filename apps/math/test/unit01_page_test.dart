import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/mastery/mastery_tracker.dart';
import 'package:lelexue_math/unit01/judge.dart';
import 'package:lelexue_math/unit01/unit01_page.dart';

const _item = Unit01Item(
  id: 'math.g3.v1.u01.k002',
  game: 'observe_choice',
  prompt: '从左边看，看到几个方块？',
  answer: '2',
  distractors: ['1', '3'],
);

void main() {
  testWidgets('答对时显示正确反馈', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: Unit01Page(items: [_item], showConcepts: false)),
      ),
    );
    await tester.tap(find.byKey(const Key('option-2')));
    await tester.pump();
    expect(find.byKey(const Key('feedback')), findsOneWidget);
    expect(find.text('对啦！你已经会从不同的地方看啦。'), findsOneWidget);
  });

  testWidgets('答错时显示提示，并可进入下一题', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: Unit01Page(items: [_item], showConcepts: false)),
      ),
    );
    await tester.tap(find.byKey(const Key('option-1')));
    await tester.pump();
    expect(find.text('别着急，换个角度再看一次。'), findsOneWidget);
    await tester.tap(find.text('下一题'));
    await tester.pump();
    expect(find.text('这一单元你学会了从不同位置观察，下一站再见！'), findsOneWidget);
  });

  testWidgets('答错时显示该题的观察角度提示（向导定稿文案）', (tester) async {
    const hinted = Unit01Item(
      id: 'math.g3.v1.u01.k002',
      game: 'observe_choice',
      prompt: '从左边看，看到几个方块？',
      answer: '2',
      distractors: ['1', '3'],
      hint: '视视：换一个位置再看看。',
    );
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: Unit01Page(items: [hinted], showConcepts: false)),
      ),
    );
    await tester.tap(find.byKey(const Key('option-1')));
    await tester.pump();
    expect(find.text('视视：换一个位置再看看。'), findsOneWidget);
    expect(find.text('别着急，换个角度再看一次。'), findsNothing);
  });

  testWidgets('作答写入掌握度记录，结算页显示本轮答对数', (tester) async {
    final tracker = MasteryTracker();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Unit01Page(
            items: const [_item],
            tracker: tracker,
            showConcepts: false,
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('option-2')));
    await tester.pump();
    expect(tracker.attemptsOf(_item.id), 1);
    await tester.tap(find.text('下一题'));
    await tester.pump();
    expect(find.text('本轮答对 1 / 1 题'), findsOneWidget);
  });

  testWidgets('知识点达到 1★ 时回调草稿', (tester) async {
    final tracker = MasteryTracker();
    for (var i = 0; i < 4; i++) {
      tracker.record(_item.id, true);
    }
    final received = <MasteryDraft>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Unit01Page(
            items: const [_item],
            showConcepts: false,
            tracker: tracker,
            onMasteryDrafts: received.addAll,
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('option-2')));
    await tester.pump();
    expect(received.map((d) => d.knowledgePointId), [_item.id]);
  });

  testWidgets('答错后可立即重试，重试答对后显示正确反馈并锁定选项', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: Unit01Page(items: [_item], showConcepts: false)),
      ),
    );
    await tester.tap(find.byKey(const Key('option-1')));
    await tester.pump();
    expect(find.text('别着急，换个角度再看一次。'), findsOneWidget);
    // 答错后选项仍可点，立即重试
    await tester.tap(find.byKey(const Key('option-2')));
    await tester.pump();
    expect(find.text('对啦！你已经会从不同的地方看啦。'), findsOneWidget);
    // 答对后选项锁定，再点错误选项不再改变反馈
    await tester.tap(find.byKey(const Key('option-1')));
    await tester.pump();
    expect(find.text('对啦！你已经会从不同的地方看啦。'), findsOneWidget);
    expect(find.text('别着急，换个角度再看一次。'), findsNothing);
  });

  testWidgets('重试不重复计入掌握度，只记第一次作答', (tester) async {
    final tracker = MasteryTracker();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Unit01Page(
            items: const [_item],
            tracker: tracker,
            showConcepts: false,
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('option-1')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('option-2')));
    await tester.pump();
    expect(tracker.attemptsOf(_item.id), 1);
    expect(tracker.totalCorrect, 0);
    await tester.tap(find.text('下一题'));
    await tester.pump();
    expect(find.text('本轮答对 0 / 1 题'), findsOneWidget);
  });

  testWidgets('答错后仍可直接点「下一题」跳过本题', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: Unit01Page(items: [_item], showConcepts: false)),
      ),
    );
    await tester.tap(find.byKey(const Key('option-1')));
    await tester.pump();
    await tester.tap(find.text('下一题'));
    await tester.pump();
    expect(find.text('这一单元你学会了从不同位置观察，下一站再见！'), findsOneWidget);
  });
}
