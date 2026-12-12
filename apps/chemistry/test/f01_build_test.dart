import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/build_loader.dart';
import 'package:lelexue_chemistry/scoring/chemistry_scoring.dart';
import 'package:lelexue_chemistry/slices/f01_build/build_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/game_kit/engines.dart';

List<BuildQuestion> _load() => parseBuildQuestions(
  File('assets/data/chemistry_unit2_build.json').readAsStringSync(),
);

void main() {
  test('数据通过校验且两道题的引擎可启动', () {
    final qs = _load();
    expect(qs.length, 2);
    for (final q in qs) {
      expect(q.parts.length, greaterThanOrEqualTo(q.slots.length));
      final e = DragBuildEngine()..start(q.toConfig(onAnswer: (_) {}));
      expect(e.tray.length, q.parts.length);
    }
    expect(qs[1].safety, isNotEmpty);
  });

  test('放错关键槽位上报 wrongCritical，改正后完成', () {
    final q = _load()[0];
    final answers = <bool>[];
    final e = DragBuildEngine()
      ..start(q.toConfig(onAnswer: (a) => answers.add(a.correct)));
    e.place('sl1', 'p1');
    e.place('sl2', 'p4');
    e.place('sl3', 'p5');
    e.place('sl4', 'p6');
    final bad = e.submit();
    expect(bad.completed, isFalse);
    expect(bad.wrongCritical, ['sl2']);
    e.clear();
    e.place('sl1', 'p1');
    e.place('sl2', 'p3');
    e.place('sl3', 'p5');
    e.place('sl4', 'p6');
    expect(e.submit().completed, isTrue);
    expect(answers, [false, true]);
  });

  test('含剂量的标签被拒绝', () {
    final raw = '''{"builds":[{"id":"x","knowledgePointId":"chemistry.g9.v1.u02.k002","level":2,"title":"t","explain":"e","answer":{"placements":{"s":"p"}},"extra":{"critical":[]},"options":{"slots":[{"id":"s","acceptsKind":["a"],"x":0,"y":0}],"parts":[{"id":"p","kind":"a","label":"盐水 20 mL"}]}}]}''';
    expect(() => parseBuildQuestions(raw), throwsFormatException);
  });

  testWidgets('页面：先读安全提示，再显示拖拽区', (tester) async {
    final q = _load()[1];
    await tester.pumpWidget(
      MaterialApp(
        home: BuildPage(
          scoring: ChemistryScoring(userId: UserId('u')),
          question: q,
        ),
      ),
    );
    expect(find.textContaining('安全提示'), findsOneWidget);
    await tester.tap(find.text('我读完了'));
    await tester.pump();
    expect(find.text('仅作教材实验示意，不在家操作'), findsOneWidget);
  });
}
