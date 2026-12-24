import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/feedback/feedback.dart';
import 'package:shared/widgets/widgets.dart';

import 'package:lelexue_chemistry/slices/report_entry.dart';

void main() {
  Widget host() => MaterialApp(
    home: LessonScaffold(
      subject: 'chemistry',
      title: 'E1 氧气的收集',
      onClose: () {},
      report: const ChemReportButton(
        targetId: 'E1',
        unit: 'u2',
        recentOps: ['pick:2'],
      ),
      body: const Center(child: Text('题干')),
    ),
  );

  testWidgets('入口在顶栏，不挡关闭与题干', (t) async {
    await t.pumpWidget(host());
    expect(find.byKey(const Key('feedbackButton')), findsOneWidget);
    expect(find.byKey(const Key('lesson-close')), findsOneWidget);
    expect(find.text('题干'), findsOneWidget);
    final btn = t.getRect(find.byKey(const Key('feedbackButton')));
    final body = t.getRect(find.text('题干'));
    expect(btn.overlaps(body), isFalse);
  });

  testWidgets('点开表单带本科模板，提交带正确位置', (t) async {
    final fake = FakeFeedbackClient();
    chemistryFeedbackClient = fake;
    await t.pumpWidget(host());
    await t.tap(find.byKey(const Key('feedbackButton')));
    await t.pumpAndSettle();
    expect(find.text('实验步骤'), findsOneWidget);
    expect(find.text('单位'), findsOneWidget);
    await t.tap(find.byKey(const Key('target:实验步骤')));
    await t.tap(find.byKey(const Key('kind:答案不对')));
    await t.tap(find.byKey(const Key('expected:我不确定')));
    await t.pump();
    await t.tap(find.text('提交'));
    await t.pumpAndSettle();
    expect(fake.submitted, hasLength(1));
    final c = fake.submitted.single.context;
    expect(c.subject, 'chemistry');
    expect(c.targetId, 'E1');
    expect(c.unit, 'u2');
    expect(c.recentOps, ['pick:2']);
    expect(fake.submitted.single.wrongTarget, 'step');
  });

  test('每个带顶栏的片页与玩法页都挂了报告问题入口', () {
    final missing = <String>[];
    for (final f in Directory('lib/slices').listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      final src = f.readAsStringSync();
      final hasBar = src.contains('AppBar') || src.contains('LessonScaffold');
      if (hasBar && !src.contains('ChemReportButton')) missing.add(f.path);
    }
    expect(missing, isEmpty);
  });
}
