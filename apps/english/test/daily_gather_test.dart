import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/daily_gather.dart';
import 'package:lelexue_english/domain/knowledge_points.dart';
import 'package:lelexue_english/domain/knowledge_status.dart';
import 'package:lelexue_english/ui/daily_gather_page.dart';

KpStatus kp(String id, KpState state) => KpStatus(
  point: KnowledgePoint(id: id, name: '据点$id', pattern: 'pattern $id'),
  state: state,
  correct: 0,
  total: 0,
);

void main() {
  group('每日集结内容（features §5、game-design §3）', () {
    test('今天要学的据点跳过已到 2★ 的，按单元顺序，最多 3 个', () {
      final g = buildDailyGather(
        statuses: [
          kp('a', KpState.mastered2),
          kp('b', KpState.notStarted),
          kp('c', KpState.inProgress),
          kp('d', KpState.notStarted),
          kp('e', KpState.notStarted),
        ],
        reviewPointIds: const [],
        dayIndex: 0,
      );
      expect([for (final s in g.learnPoints) s.point.id], ['b', 'c', 'd']);
      expect(g.headline, '今天要点亮 3 个据点。');
    });

    test('需要复习的据点显示名称；编号不在清单中时显示编号', () {
      final g = buildDailyGather(
        statuses: [kp('a', KpState.inProgress)],
        reviewPointIds: const ['a', 'zz'],
        dayIndex: 0,
      );
      expect(g.reviewPointNames, ['据点a', 'zz']);
      expect(g.headline, '今天要点亮 1 个据点，复习 2 个遗迹。');
    });

    test('没有新据点也没有复习时，给出明确的一句话', () {
      final g = buildDailyGather(
        statuses: [kp('a', KpState.mastered2)],
        reviewPointIds: const [],
        dayIndex: 0,
      );
      expect(g.learnPoints, isEmpty);
      expect(g.headline, '今天没有安排新的据点。');
    });

    test('只有复习时，标题只说复习', () {
      final g = buildDailyGather(
        statuses: [kp('a', KpState.mastered2)],
        reviewPointIds: const ['a'],
        dayIndex: 0,
      );
      expect(g.headline, '今天复习 1 个遗迹。');
    });

    test('吐槽按天轮换，负数序号也不越界', () {
      String quipOf(int day) => buildDailyGather(
        statuses: const [],
        reviewPointIds: const [],
        dayIndex: day,
      ).quip;
      final n = dailyGatherQuips.length;
      expect(quipOf(0), dailyGatherQuips[0]);
      expect(quipOf(1), dailyGatherQuips[1 % n]);
      expect(quipOf(n), dailyGatherQuips[0]);
      expect(quipOf(-1), dailyGatherQuips[n - 1]);
    });
  });

  group('今日集结页面', () {
    testWidgets('显示标题、今天要学的据点与复习空状态', (tester) async {
      final gather = buildDailyGather(
        statuses: [kp('a', KpState.notStarted)],
        reviewPointIds: const [],
        dayIndex: 0,
      );
      await tester.pumpWidget(
        MaterialApp(
          home: DailyGatherPage(unitCode: 'Unit 1', gather: gather),
        ),
      );
      expect(find.text('今日集结 · Unit 1'), findsOneWidget);
      expect(find.text('今天要点亮 1 个据点。'), findsOneWidget);
      expect(find.text('据点a'), findsOneWidget);
      expect(find.text('今天没有需要复习的据点。'), findsOneWidget);
      expect(find.byKey(const ValueKey('gather-start')), findsOneWidget);
    });

    testWidgets('「开始」返回上一页', (tester) async {
      final gather = buildDailyGather(
        statuses: const [],
        reviewPointIds: const [],
        dayIndex: 0,
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) =>
                        DailyGatherPage(unitCode: 'Unit 1', gather: gather),
                  ),
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(find.text('今天没有新的据点。'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('gather-start')));
      await tester.pumpAndSettle();
      expect(find.text('今日集结 · Unit 1'), findsNothing);
    });
  });
}
