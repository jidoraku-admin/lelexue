import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/build_loader.dart';
import 'package:lelexue_chemistry/content/build_run_model.dart';
import 'package:lelexue_chemistry/scoring/chemistry_scoring.dart';
import 'package:lelexue_chemistry/slices/f01_build/build_page.dart';
import 'package:lelexue_chemistry/slices/f01_build/build_run_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';

/// C-IN-87：红绿按槽的正确答案判，与放置顺序无关；放错类型有提示；先错后对不写「别灰心」。
BuildQuestion _q(String file, String key) =>
    parseBuildQuestions(File('assets/rj/g9a/data/$file').readAsStringSync())
        .firstWhere((b) => buildRunKey(b) == key);

BuildRunSpec _run(String key) => parseBuildRunSpecs(
  File('assets/rj/g9a/data/chemistry_build_run.json').readAsStringSync(),
)[key]!;

Future<void> _put(WidgetTester tester, String slot, String part) async {
  await tester.ensureVisible(find.byKey(ValueKey('part-$part')));
  await tester.tap(find.byKey(ValueKey('part-$part')));
  await tester.pump();
  await tester.ensureVisible(find.byKey(ValueKey('slot-$slot')));
  await tester.pump();
  await tester.tap(find.byKey(ValueKey('slot-$slot')));
  await tester.pump();
}

Future<void> _open(WidgetTester tester, Widget page) async {
  await tester.binding.setSurfaceSize(const Size(400, 900));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(MaterialApp(home: page));
  await tester.tap(find.text('我读完了'));
  await tester.pump();
}

void main() {
  final q = _q('chemistry_unit2_build.json', 'B2-1');
  ChemistryScoring sc() => ChemistryScoring(userId: UserId('u'));

  testWidgets('乱序放对（先第 4 槽再第 3 槽…）全绿、出结算入口', (tester) async {
    await _open(
      tester,
      BuildRunPage(scoring: sc(), question: q, run: _run('B2-1')),
    );
    await _put(tester, 'sl4', 'p6');
    await _put(tester, 'sl3', 'p5');
    await _put(tester, 'sl2', 'p3');
    await _put(tester, 'sl1', 'p1');
    await tester.ensureVisible(find.text('试运行'));
    await tester.tap(find.text('试运行'));
    await tester.pump();
    expect(find.textContaining('装置运行正常'), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('run-to-settlement')));
    await tester.tap(find.byKey(const Key('run-to-settlement')));
    await tester.pump();
    expect(find.byKey(const Key('chem-settlement')), findsOneWidget);
    expect(find.textContaining('别灰心'), findsNothing);
  });

  testWidgets('放错类型零件：提示该槽要放哪一类', (tester) async {
    await _open(
      tester,
      BuildRunPage(scoring: sc(), question: q, run: _run('B2-1')),
    );
    await _put(tester, 'sl4', 'p5'); // 塞子放进集气瓶槽
    expect(find.byKey(const Key('build-kind-hint')), findsOneWidget);
    expect(find.textContaining('这一处要放集气瓶'), findsOneWidget);
  });

  testWidgets('先错后对：结算不写「别灰心」，星级与答对一致', (tester) async {
    await _open(tester, BuildPage(scoring: sc(), question: q));
    await _put(tester, 'sl1', 'p2'); // 空水槽
    await _put(tester, 'sl2', 'p3');
    await _put(tester, 'sl3', 'p5');
    await _put(tester, 'sl4', 'p6');
    await tester.ensureVisible(find.text('检查'));
    await tester.tap(find.text('检查'));
    await tester.pump();
    expect(find.textContaining('还有槽位不对'), findsOneWidget);
    expect(find.text('我知道了'), findsNothing); // C-IN-88：失败是提示条，不是要关的卡
    await _put(tester, 'sl1', 'p1');
    await tester.ensureVisible(find.text('检查'));
    await tester.tap(find.text('检查'));
    await tester.pump();
    await tester.ensureVisible(find.byKey(const Key('build-to-settlement')));
    await tester.tap(find.byKey(const Key('build-to-settlement')));
    await tester.pump();
    expect(find.byKey(const Key('chem-settlement')), findsOneWidget);
    expect(find.textContaining('别灰心'), findsNothing);
    expect(find.text('做得不错！'), findsOneWidget); // 失败一次后成功 2 星
  });
}
