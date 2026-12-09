import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/daily_gather.dart';
import 'package:lelexue_english/domain/daily_session.dart';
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
}
