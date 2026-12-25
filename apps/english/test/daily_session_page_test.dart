import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/daily_complete.dart';
import 'package:lelexue_english/domain/daily_gather.dart';
import 'package:lelexue_english/domain/daily_plan.dart';
import 'package:lelexue_english/domain/daily_session.dart';
import 'package:lelexue_english/domain/review_card.dart';
import 'package:lelexue_english/ui/daily_session_page.dart';
import 'package:material_ui/material_ui.dart';

const _gather = DailyGather(
  headline: '今天要点亮 1 个据点。',
  learnPoints: [],
  reviewPointNames: ['问候'],
  quip: '出发吧',
);

Widget _app(SessionPlan plan, {VoidCallback? onLearn}) => MaterialApp(
  home: DailySessionPage(
    unitCode: 'U1',
    plan: plan,
    gather: _gather,
    onOpenLearn: onLearn == null ? null : () async => onLearn(),
  ),
);

void main() {
  testWidgets('完整流程：集结→故事(跳过)→新学→复习→完成', (tester) async {
    var opened = 0;
    await tester.pumpWidget(
      _app(
        const SessionPlan(hasStory: true, hasLearn: true, hasReview: true),
        onLearn: () => opened++,
      ),
    );
    expect(find.byKey(const ValueKey('session-headline')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('session-next')));
    await tester.pump();
    expect(find.byKey(const ValueKey('session-skip-story')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('session-skip-story')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('session-open-learn')));
    expect(opened, 1);
    await tester.tap(find.byKey(const ValueKey('session-next')));
    await tester.pump();
    expect(find.textContaining('复习：问候'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('session-next')));
    await tester.pump();
    expect(find.byKey(const ValueKey('session-done')), findsOneWidget);
    expect(find.byKey(const ValueKey('session-replay-story')), findsOneWidget);
  });

  testWidgets('没有内容的段被略去', (tester) async {
    await tester.pumpWidget(
      _app(
        const SessionPlan(hasStory: false, hasLearn: false, hasReview: false),
      ),
    );
    expect(find.byKey(const ValueKey('session-chip-story')), findsNothing);
    expect(find.byKey(const ValueKey('session-chip-learn')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('session-next')));
    await tester.pump();
    expect(find.byKey(const ValueKey('session-done')), findsOneWidget);
    expect(find.byKey(const ValueKey('session-replay-story')), findsNothing);
  });

  testWidgets('连续学习满 20 分钟出现休息提示，可关闭，再满 20 分钟再次提示', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: DailySessionPage(
          unitCode: 'U1',
          plan: SessionPlan(hasStory: false, hasLearn: true, hasReview: false),
          gather: _gather,
          restTick: Duration(seconds: 1),
          restTickCredit: Duration(minutes: 10),
        ),
      ),
    );
    const banner = ValueKey('session-rest-banner');
    expect(find.byKey(banner), findsNothing);
    await tester.pump(const Duration(seconds: 1));
    expect(find.byKey(banner), findsNothing);
    await tester.pump(const Duration(seconds: 1));
    expect(find.byKey(banner), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('session-rest-dismiss')));
    await tester.pump();
    expect(find.byKey(banner), findsNothing);
    await tester.pump(const Duration(seconds: 2));
    expect(find.byKey(banner), findsOneWidget);
  });

  testWidgets('完成页显示今日已完成与明日预告（EN-T-024）', (tester) async {
    const a = DailyTask(id: 'a', kind: DailyTaskKind.learn);
    final rec = DailyPlanDay(
      day: DateTime(2026, 12, 11),
      tasks: [a],
      doneIds: {'a'},
    );
    final summary = buildDailyComplete(
      today: rec,
      ledger: DailyPlanLedger({rec.day: rec}),
      teaserZh: '门后有只小箱子',
    );
    await tester.pumpWidget(
      MaterialApp(
        home: DailySessionPage(
          unitCode: 'U1',
          plan: const SessionPlan(
            hasStory: false,
            hasLearn: false,
            hasReview: false,
          ),
          gather: _gather,
          loadComplete: () async => summary,
        ),
      ),
    );
    await tester.tap(find.byKey(const ValueKey('session-next')));
    await tester.pump();
    await tester.pump();
    expect(find.text('今日已完成，明天见'), findsOneWidget);
    expect(find.text('今日完成 1/1 项'), findsOneWidget);
    expect(find.textContaining('门后有只小箱子'), findsOneWidget);
  });

  testWidgets('完成页读取失败时仍显示默认完成语', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: DailySessionPage(
          unitCode: 'U1',
          plan: const SessionPlan(
            hasStory: false,
            hasLearn: false,
            hasReview: false,
          ),
          gather: _gather,
          loadComplete: () async => throw StateError('x'),
        ),
      ),
    );
    await tester.tap(find.byKey(const ValueKey('session-next')));
    await tester.pump();
    await tester.pump();
    expect(find.byKey(const ValueKey('session-done')), findsOneWidget);
    expect(
      find.byKey(const ValueKey('session-complete-headline')),
      findsNothing,
    );
  });

  testWidgets('复习环节显示复习卡（WBS 11.2），空卡片不显示', (tester) async {
    Widget app(ReviewCard? card) => MaterialApp(
      home: DailySessionPage(
        unitCode: 'U1',
        plan: const SessionPlan(
          hasStory: false,
          hasLearn: false,
          hasReview: true,
        ),
        gather: _gather,
        reviewCard: card,
        pointNames: const {'kp1': '问候'},
      ),
    );
    await tester.pumpWidget(
      app(
        const ReviewCard(
          knowledgePointIds: ['kp1', 'kp9'],
          questionCount: 10,
          remaining: 2,
        ),
      ),
    );
    await tester.tap(find.byKey(const ValueKey('session-next')));
    await tester.pump();
    expect(find.byKey(const ValueKey('session-review-card')), findsOneWidget);
    expect(find.text('最需要复习：问候、kp9'), findsOneWidget);
    expect(find.text('约 10 题；另有 2 个明天继续'), findsOneWidget);

    await tester.pumpWidget(
      app(
        const ReviewCard(knowledgePointIds: [], questionCount: 0, remaining: 0),
      ),
    );
    expect(find.byKey(const ValueKey('session-review-card')), findsNothing);
  });

  testWidgets('新学与复习点「这一段完成了」时通知 onPhaseDone（20.2）', (tester) async {
    final done = <SessionPhase>[];
    await tester.pumpWidget(
      MaterialApp(
        home: DailySessionPage(
          unitCode: 'U1',
          plan: const SessionPlan(
            hasStory: false,
            hasLearn: true,
            hasReview: true,
          ),
          gather: _gather,
          onPhaseDone: done.add,
        ),
      ),
    );
    await tester.tap(find.byKey(const ValueKey('session-next'))); // 出发
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('session-next'))); // 新学完成
    await tester.pump();
    expect(done, [SessionPhase.learn]);
    await tester.tap(find.byKey(const ValueKey('session-next'))); // 复习完成
    await tester.pump();
    expect(done, [SessionPhase.learn, SessionPhase.review]);
    expect(find.byKey(const ValueKey('session-done')), findsOneWidget);
  });

  testWidgets('onPhaseDone 抛错不影响学习流程', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: DailySessionPage(
          unitCode: 'U1',
          plan: const SessionPlan(
            hasStory: false,
            hasLearn: true,
            hasReview: false,
          ),
          gather: _gather,
          onPhaseDone: (_) => throw StateError('x'),
        ),
      ),
    );
    await tester.tap(find.byKey(const ValueKey('session-next')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('session-next')));
    await tester.pump();
    expect(find.byKey(const ValueKey('session-done')), findsOneWidget);
  });

  testWidgets('走到完成页能看到乐乐、星级、返回（EN-T-400）', (tester) async {
    await tester.pumpWidget(
      _app(
        const SessionPlan(hasStory: false, hasLearn: true, hasReview: false),
      ),
    );
    await tester.tap(find.byKey(const ValueKey('session-next')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('session-next')));
    await tester.pump();
    await tester.pump();
    expect(find.byKey(const ValueKey('session-done')), findsOneWidget);
    expect(find.byKey(const ValueKey('session-lele')), findsOneWidget);
    expect(find.byKey(const ValueKey('session-stars')), findsOneWidget);
    expect(find.byKey(const ValueKey('session-exit')), findsOneWidget);
  });
}
