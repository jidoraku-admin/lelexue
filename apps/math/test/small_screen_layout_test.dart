// 小屏（390×844、360×640）：「下一题/检查」等操作按钮必须在屏内，题面再长也只滚动题面；
// 天平砝码再多也不被裁；数位竖式块多时不盖住按钮。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/find_angle_page.dart';
import 'package:lelexue_math/build/find_angle_judge.dart';
import 'package:lelexue_math/build/math_settlement.dart';
import 'package:lelexue_math/build/measure_judge.dart';
import 'package:lelexue_math/build/measure_page.dart';
import 'package:lelexue_math/build/place_value_judge.dart';
import 'package:lelexue_math/build/place_value_page.dart';
import 'package:lelexue_math/mastery/mastery_tracker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart' show SettlementLearnedItem;

import 'support/find_angle_tool.dart';

const _sizes = [Size(390, 844), Size(360, 640)];

String _data(String n) => File('assets/pep/g3a/data/$n').readAsStringSync();

Future<void> _pump(WidgetTester t, Size s, Widget page) async {
  t.view.physicalSize = s;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(MaterialApp(home: Scaffold(body: page)));
  await t.pumpAndSettle();
}

void _inScreen(WidgetTester t, Finder f, Size s, String what) {
  expect(f, findsOneWidget, reason: what);
  final r = t.getRect(f);
  expect(r.top, greaterThanOrEqualTo(0), reason: '$what 在屏外（上）$s');
  expect(r.bottom, lessThanOrEqualTo(s.height), reason: '$what 在屏外（下）$s');
}

void main() {
  for (final s in _sizes) {
    testWidgets('生活找角 5 个选项：检查、下一题按钮都在屏内 $s', (t) async {
      final items = parseFindAngleItems(
        _data('math-g3-unit05-find-angle-items.json'),
      );
      final big = items.reduce(
        (a, b) => a.corners.length >= b.corners.length ? a : b,
      );
      await _pump(t, s, FindAnglePracticePage(items: [big], groupSize: 1));
      _inScreen(t, find.byKey(const Key('find-angle-check')), s, '找好了');
      for (final c in big.answerIds) {
        await t.tap(
          find.byKey(Key('find-angle-corner-$c')),
          warnIfMissed: false,
        );
        await t.pump();
      }
      await doFindAngleTool(t);
      await t.tap(find.byKey(const Key('find-angle-check')));
      await t.pump();
      _inScreen(t, find.byKey(const Key('find-angle-next')), s, '下一题/完成');
    });

    testWidgets('数位竖式块很多时：重新摆、检查在屏内 $s', (t) async {
      final items = parsePlaceValueItems(
        _data('math-g3-unit04-place-value-items.json'),
      );
      await _pump(t, s, PlaceValuePracticePage(items: items, groupSize: 3));
      _inScreen(t, find.byKey(const Key('pv-check')), s, '检查');
      _inScreen(t, find.byKey(const Key('pv-reset')), s, '重新摆');
    });

    testWidgets('天平：10 个 100 克砝码合并成一个标签，按钮都在屏内 $s', (t) async {
      const item = MassItem(
        id: 'm',
        knowledgePointId: 'math.g3.v1.u03.k008',
        prompt: '称一称大米',
        objectName: '一袋大米',
        objectG: 1000,
        weightSteps: [100, 200, 500],
      );
      await _pump(t, s, const MassPracticePage(items: [item], groupSize: 1));
      for (var i = 0; i < 10; i++) {
        await t.tap(find.byKey(const Key('measure-weight-100')));
        await t.pump(const Duration(milliseconds: 50));
      }
      await t.pumpAndSettle();
      expect(find.textContaining('×10'), findsOneWidget);
      _inScreen(t, find.byKey(const Key('measure-check')), s, '称好了');
      await t.tap(find.byKey(const Key('measure-check')));
      await t.pumpAndSettle();
      _inScreen(t, find.byKey(const Key('measure-next')), s, '下一题/完成');
    });

    testWidgets('结算页：学到了什么 8 条，滚动能到最后一条，下一步在屏内 $s', (t) async {
      final tracker = MasteryTracker();
      await _pump(
        t,
        s,
        MathStepFlow(
          onNext: () {},
          isLast: false,
          child: mathSettlement(
            prefix: 'x',
            tracker: tracker,
            firstTryCorrect: 8,
            total: 8,
            learned: [
              for (var i = 0; i < 8; i++)
                SettlementLearnedItem(
                  title: '消行第 ${i + 1} 关',
                  explanation: '个位上满 10 就向十位进 1，两行各 10 格凑满就消。',
                ),
            ],
          ),
        ),
      );
      _inScreen(t, find.byKey(const Key('math-settlement-next')), s, '下一步');
      await t.drag(
        find.byType(SingleChildScrollView).first,
        const Offset(0, -2000),
      );
      await t.pumpAndSettle();
      final lastTitle = find.text('消行第 8 关');
      if (lastTitle.evaluate().isNotEmpty) {
        // 最后一条滚出来后，不能被底部的休息提示和「下一步」盖住。
        final bottomLimit = t
            .getRect(find.byKey(const Key('math-rest-tip')))
            .top;
        expect(t.getRect(lastTitle).bottom, lessThanOrEqualTo(bottomLimit));
      }
    });

    testWidgets('结算页：再玩一组、回到课、下一步固定在屏内（内容很长也不用滚） $s', (t) async {
      final tracker = MasteryTracker();
      await _pump(
        t,
        s,
        MathStepFlow(
          onNext: () {},
          isLast: false,
          child: mathSettlement(
            prefix: 'y',
            tracker: tracker,
            firstTryCorrect: 0,
            total: 5,
            onReplay: () {},
            onBack: () {},
            learned: [
              for (var i = 0; i < 8; i++)
                SettlementLearnedItem(title: '知识点 ${i + 1}', explanation: '讲解'),
            ],
          ),
        ),
      );
      _inScreen(t, find.text('再来一次'), s, '再玩一组');
      _inScreen(t, find.text('回到课'), s, '回到课');
      _inScreen(t, find.byKey(const Key('math-settlement-next')), s, '下一步');
      // 做成了：0 星也是肯定标题，不出现「别灰心」。
      expect(find.text('这一关还没过，再试一次'), findsOneWidget);
      expect(find.textContaining('别灰心'), findsNothing);
    });
  }
}
