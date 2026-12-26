import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/build_loader.dart';
import 'package:lelexue_chemistry/content/build_run_model.dart';
import 'package:lelexue_chemistry/scoring/chemistry_scoring.dart';
import 'package:lelexue_chemistry/slices/f01_build/build_run_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';

/// 课题3「搭水分子 H₂O」：窄屏上标题不被截断，放错给出针对这一处的提示，放对后运行成功。
void main() {
  final q = parseBuildQuestions(
    File('assets/rj/g9a/data/chemistry_unit4_build.json').readAsStringSync(),
  ).firstWhere((b) => buildRunKey(b) == 'F4-3');
  final run = parseBuildRunSpecs(
    File('assets/rj/g9a/data/chemistry_build_run.json').readAsStringSync(),
  )['F4-3']!;

  testWidgets('F4-3：先放错出具体原因，再改对运行成功', (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        home: BuildRunPage(
          scoring: ChemistryScoring(userId: UserId('u')),
          question: q,
          run: run,
        ),
      ),
    );
    await tester.pump();
    expect(find.textContaining('搭水分子 H₂O'), findsOneWidget);
    Future<void> put(String slot, String part) async {
      await tester.ensureVisible(find.byKey(ValueKey('part-$part')));
      await tester.tap(find.byKey(ValueKey('part-$part')));
      await tester.pump();
      await tester.ensureVisible(find.byKey(ValueKey('slot-$slot')));
      await tester.pump();
      await tester.tap(find.byKey(ValueKey('slot-$slot')));
      await tester.pump();
    }

    String partOf(String label) =>
        q.parts.firstWhere((p) => p.label == label).id;
    await put('sl1', partOf('1 个氢原子'));
    await put('sl2', partOf('1 个氧原子'));
    await tester.ensureVisible(find.text('试运行'));
    await tester.tap(find.text('试运行'));
    await tester.pump();
    expect(find.byKey(const Key('run-reason-sl1')), findsOneWidget);
    expect(find.textContaining('+1 价'), findsWidgets);
    await tester.ensureVisible(find.byKey(const ValueKey('slot-sl1')));
    await tester.tap(find.byKey(const ValueKey('slot-sl1')));
    await tester.pump();
    await put('sl1', partOf('2 个氢原子'));
    await tester.ensureVisible(find.text('试运行'));
    await tester.tap(find.text('试运行'));
    await tester.pump();
    expect(find.textContaining('搭好了'), findsOneWidget);
  });
}
