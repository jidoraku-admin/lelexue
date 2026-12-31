import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/ui/english_settlement.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/lx_ui.dart';
import 'package:shared/widgets/settlement_panel.dart';

/// EN-T-720：360×640 等矮屏，结算页「下一步」「再练一次」「回到课」都在可视范围内、互不重叠、点得到。
void main() {
  for (final c in [
    (0, 640.0),
    (3, 560.0),
    (8, 640.0),
    (8, 480.0),
    (8, 840.0),
  ]) {
    testWidgets(
      '${c.$2 == 840 ? 1905 : 360}×${c.$2.toInt()}，${c.$1} 个知识点：底栏两个按钮 + 回到课小字都够得着不叠',
      (tester) async {
        tester.view.physicalSize = Size(c.$2 == 840 ? 1905 : 360, c.$2);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        var next = 0, replay = 0, back = 0;
        await tester.pumpWidget(
          MaterialApp(
            home: EnglishSettlement(
              firstTryCorrect: 18,
              total: 23,
              replayLabel: '再练一次',
              learned: [
                for (var i = 0; i < c.$1; i++)
                  SettlementLearnedItem(title: 'word$i', explanation: 'e'),
              ],
              onNext: () => next++,
              onReplay: () => replay++,
              onBack: () => back++,
            ),
          ),
        );
        await tester.pumpAndSettle();
        final rects = [
          for (final t in ['下一步', '再练一次'])
            tester.getRect(find.widgetWithText(LxButton, t)),
          tester.getRect(find.widgetWithText(TextButton, '回到课')),
        ];
        for (final r in rects) {
          expect(r.top, greaterThanOrEqualTo(0));
          expect(r.bottom, lessThanOrEqualTo(c.$2));
          expect(r.height, greaterThanOrEqualTo(40));
        }
        for (var i = 0; i < rects.length; i++) {
          for (var j = i + 1; j < rects.length; j++) {
            expect(rects[i].overlaps(rects[j]), isFalse, reason: '$i 与 $j 重叠');
          }
        }
        await tester.tap(find.text('下一步'));
        await tester.tap(find.text('再练一次'));
        await tester.tap(find.text('回到课'));
        expect([next, replay, back], [1, 1, 1]);
      },
    );
  }
}
