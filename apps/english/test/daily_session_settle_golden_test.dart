import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/daily_gather.dart';
import 'package:lelexue_english/domain/daily_session.dart';
import 'package:lelexue_english/ui/daily_session_page.dart';
import 'package:material_ui/material_ui.dart';

/// EN-T-400：决定 0094 验收口径——每日学习完成页（乐乐 + 星级 + 返回）的 golden。
void main() {
  testWidgets('每日学习完成页：有乐乐、星级、返回', (tester) async {
    tester.view.physicalSize = const Size(600, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(
        home: RepaintBoundary(
          key: ValueKey('golden'),
          child: DailySessionPage(
            unitCode: 'U1',
            plan: SessionPlan(
              hasStory: false,
              hasLearn: true,
              hasReview: false,
            ),
            gather: DailyGather(
              headline: '今天要点亮 1 个据点。',
              learnPoints: [],
              reviewPointNames: [],
              quip: '出发吧',
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const ValueKey('session-next')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('session-next')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byKey(const ValueKey('session-lele')), findsOneWidget);
    await expectLater(
      find.byKey(const ValueKey('golden')),
      matchesGoldenFile('goldens/daily_session_settle.png'),
    );
  });
}
