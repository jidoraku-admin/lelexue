// MA-65：结算页冒烟测试第四批（#4438）。
// 找角、质量（天平）、条块搭长度：玩到结算页，390 与 1280 宽下显示结果、不溢出、不空白。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared/game_kit/engines.dart';
import 'package:shared/widgets/drag_build_view.dart';
import 'package:lelexue_math/build/find_angle_judge.dart';
import 'package:lelexue_math/build/find_angle_page.dart';
import 'package:lelexue_math/build/length_judge.dart';
import 'package:lelexue_math/build/length_page.dart';
import 'package:lelexue_math/build/measure_judge.dart';
import 'package:lelexue_math/build/measure_page.dart';
import 'package:material_ui/material_ui.dart';

String _data(String name) =>
    File('assets/pep/g3a/data/math-g3-$name.json').readAsStringSync();

void main() {
  final angle = parseFindAngleItems(_data('unit05-find-angle-items')).first;
  final mass = parseMassItems(_data('unit03-measure-items')).first;
  const length = LengthItem(
    id: 'smoke-length',
    knowledgePointId: 'math.g3.v1.u03.k001',
    prompt: '拼出 3 厘米',
    targetMm: 30,
    allowedUnits: ['cm'],
  );

  Future<void> tapKey(WidgetTester t, String k) async {
    final f = find.byKey(Key(k));
    await t.ensureVisible(f);
    await t.tap(f);
    await t.pump();
  }

  Future<void> toSummary(WidgetTester t, String p) async {
    await tapKey(t, '$p-next');
    expect(t.takeException(), isNull);
    expect(find.byKey(Key('$p-summary')), findsOneWidget);
    expect(find.textContaining('答对'), findsOneWidget);
  }

  for (final width in [390.0, 1280.0]) {
    void setView(WidgetTester t) {
      t.view.physicalSize = Size(width, width < 600 ? 844 : 900);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
    }

    testWidgets('找角练习 ${width.toInt()} 宽：玩到结算页并显示结果', (t) async {
      setView(t);
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(body: FindAnglePracticePage(items: [angle])),
        ),
      );
      for (final id in angle.answerIds) {
        await tapKey(t, 'find-angle-corner-$id');
      }
      await tapKey(t, 'find-angle-check');
      await toSummary(t, 'find-angle');
    });

    testWidgets('质量练习 ${width.toInt()} 宽：玩到结算页并显示结果', (t) async {
      setView(t);
      await t.pumpWidget(
        MaterialApp(home: Scaffold(body: MassPracticePage(items: [mass]))),
      );
      // 从大到小贪心加砝码，直到总质量落入误差范围。
      final steps = [...mass.weightSteps]..sort((a, b) => b.compareTo(a));
      var total = 0;
      for (final w in steps) {
        while (total + w <= mass.objectG) {
          await tapKey(t, 'measure-weight-$w');
          total += w;
        }
      }
      await tapKey(t, 'measure-check');
      await toSummary(t, 'measure');
    });

    testWidgets('条块搭长度 ${width.toInt()} 宽：玩到结算页并显示结果', (t) async {
      setView(t);
      await t.pumpWidget(
        MaterialApp(home: Scaffold(body: LengthPracticePage(items: [length]))),
      );
      final view = t.widget<DragBuildView>(find.byType(DragBuildView));
      final DragBuildEngine e = view.engine;
      for (var i = 0; i < 3; i++) {
        e.place('s$i', 'cm-$i');
      }
      e.submit();
      await t.pump();
      await toSummary(t, 'length');
    });
  }
}
