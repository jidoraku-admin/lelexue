// MA-186：360×640 / 390×844 结算页不挤坏（MA-182 问题①）。
// 星星不被压缩、「学到了什么」列表可见可点开、按钮不挤占内容区、无溢出。
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';
import 'package:lelexue_math/build/math_settlement.dart';
import 'package:lelexue_math/mastery/mastery_tracker.dart';
import 'package:lelexue_math/build/sum_pick_judge.dart';
import 'package:lelexue_math/build/sum_pick_page.dart';

const _one = '''
{"groupSize":1,"items":[
{"id":"a1","itemType":"math.build","variant":"sum_pick","knowledgePoint":"math.g3.v1.u02.k001","prompt":"第一关","target":10,"rows":[[4,6]],"needGroups":1,"solution":[[0,0,0,1]],"learned":{"title":"凑十","explain":"4+6=10"}}
]}
''';

void main() {
  final learned = [
    for (var i = 0; i < 4; i++)
      SettlementLearnedItem(title: '知识点$i', explanation: '讲解$i'),
  ];
  for (final (w, h, ts) in [
    (360.0, 640.0, 1.0),
    (360.0, 640.0, 1.3),
    (390.0, 844.0, 1.0),
  ]) {
    for (final last in [false, true]) {
      testWidgets('数学结算 $w x $h 字体 $ts 最后一步=$last：星星与列表可见', (tester) async {
        tester.view.physicalSize = Size(w, h);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          MaterialApp(
            builder: (c, child) => MediaQuery(
              data: MediaQuery.of(c)
                  .copyWith(textScaler: TextScaler.linear(ts)),
              child: child!,
            ),
            home: Scaffold(
              body: MathStepFlow(
                onNext: () {},
                isLast: last,
                child: mathSettlement(
                  prefix: 't',
                  tracker: MasteryTracker(),
                  firstTryCorrect: 1,
                  total: 3,
                  learned: learned,
                  onReplay: () {},
                  onBack: () {},
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        expect(tester.takeException(), isNull);
        final stars = tester.getRect(find.byType(LxStars));
        expect(stars.height, greaterThanOrEqualTo(40), reason: '星星不被压扁');
        final list = tester.getRect(find.byType(SettlementLearnedList));
        expect(list.height, greaterThan(40), reason: '学到了什么列表有高度');
        final next = tester.getRect(
          find.byKey(const Key('math-settlement-next')),
        );
        expect(next.bottom, lessThanOrEqualTo(h));
        expect(list.top, lessThan(next.top));
      });
    }
  }

  for (final size in const [Size(360, 640), Size(390, 844)]) {
    testWidgets(
      '凑数框选真实页 ${size.width.toInt()}×${size.height.toInt()}：结算有星、列表可见',
      (t) async {
        t.view.physicalSize = size;
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        await t.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: MathStepFlow(
                onNext: () {},
                isLast: false,
                child: SumPickPracticePage(
                  items: parseSumPickItems(_one),
                  tracker: MasteryTracker(),
                  playSound: false,
                ),
              ),
            ),
          ),
        );
        await t.tap(find.byKey(const Key('sum-pick-cell-0-0')));
        await t.pump();
        await t.tap(find.byKey(const Key('sum-pick-cell-0-1')));
        await t.pump();
        await t.tap(find.byKey(const Key('sum-pick-next')));
        await t.pump();
        expect(t.takeException(), isNull);
        expect(
          t.getRect(find.byType(LxStars)).height,
          greaterThanOrEqualTo(40),
        );
        expect(
          t.getRect(find.byType(SettlementLearnedList)).height,
          greaterThan(40),
        );
        expect(find.text('一次答对 1 / 1 题'), findsOneWidget);
      },
    );
  }
}
