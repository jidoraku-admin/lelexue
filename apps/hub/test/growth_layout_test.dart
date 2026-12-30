import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_hub/growth_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/subject_code.dart';
import 'package:shared/growth/growth_summary.dart';
import 'package:shared/growth/learned_overview.dart';
import 'package:shared/widgets/ui_kit.dart';

final _now = DateTime.utc(2026, 12, 30);
GrowthSummary _summary({bool empty = false}) => GrowthSummary.build(
      records: empty
          ? const {}
          : {
              SubjectCode.math: [
                MasteryRecord(knowledgePointId: 'm1', level: 3, achievedAt: DateTime.utc(2026, 12, 29)),
                MasteryRecord(knowledgePointId: 'm2', level: 1, achievedAt: DateTime.utc(2026, 12, 20)),
              ],
              SubjectCode.english: [
                MasteryRecord(knowledgePointId: 'e1', level: 2, achievedAt: DateTime.utc(2026, 12, 28)),
              ],
            },
      names: {
        SubjectCode.math: {'m1': '混合运算', 'm2': '小括号'},
        SubjectCode.english: {'e1': '问候'},
      },
      totalOnline: {SubjectCode.math: 10, SubjectCode.english: 8},
      reviewDue: const {SubjectCode.math: 3},
      now: _now,
    );

Future<void> _pump(WidgetTester t, Size size, {bool empty = false}) async {
  await t.binding.setSurfaceSize(size);
  addTearDown(() => t.binding.setSurfaceSize(null));
  await t.pumpWidget(MaterialApp(
    theme: UiTokens.theme(),
    home: Scaffold(
      body: ChildGrowthView(
        summary: _summary(empty: empty),
        learned: empty
            ? [SubjectLearned(subject: SubjectCode.math, learnedCount: 0)]
            : [SubjectLearned(subject: SubjectCode.math, learnedCount: 2)],
        lessons: empty
            ? const {}
            : const {
                SubjectCode.math: GrowthLessonStat(4, 40),
                SubjectCode.english: GrowthLessonStat(1, 18),
              },
        recent: empty
            ? const []
            : const [GrowthRecentLesson(subject: SubjectCode.math, label: '数学 · 混合运算')],
      ),
    ),
  ));
  await t.pump();
}

void main() {
  for (final size in const [Size(360, 640), Size(1280, 800), Size(1905, 840)]) {
    final tag = '${size.width.toInt()}×${size.height.toInt()}';
    testWidgets('成长页有记录 $tag：不溢出，已完成 N / M 课', (t) async {
      await _pump(t, size);
      expect(t.takeException(), isNull);
      expect(find.textContaining('已完成 5 / 58 课'), findsOneWidget);
      expect(find.byKey(const Key('growth-lessons-math')), findsOneWidget);
      expect(find.text('已完成 4 / 40 课'), findsOneWidget);
      expect(find.byKey(const Key('growth-card')), findsOneWidget);
      expect(find.text('今天该复习 3 个'), findsWidgets);
    });
    testWidgets('成长页空状态 $tag：不溢出，有空状态文案', (t) async {
      await _pump(t, size, empty: true);
      expect(t.takeException(), isNull);
      expect(find.textContaining('还没有记录'), findsOneWidget);
      expect(find.byKey(const Key('growth-card-empty')), findsOneWidget);
    });
  }

  testWidgets('宽屏双栏：科目卡在左、成长卡在右；手机单列成长卡在上', (t) async {
    await _pump(t, const Size(1905, 840));
    final card = t.getTopLeft(find.byKey(const Key('growth-card')));
    final subj = t.getTopLeft(find.byKey(const Key('growth-subject-math')));
    expect(card.dx, greaterThan(subj.dx + 300));
    await _pump(t, const Size(360, 640));
    final c2 = t.getTopLeft(find.byKey(const Key('growth-card')));
    final s2 = t.getTopLeft(find.byKey(const Key('growth-subject-math')));
    expect(c2.dy, lessThan(s2.dy));
    expect((c2.dx - s2.dx).abs(), lessThan(1));
  });
}
