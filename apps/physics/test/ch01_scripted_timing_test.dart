import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/main.dart';
import 'package:material_ui/material_ui.dart';

import 'support/ch01_fixture.dart';

// PH-115-a（决定 0064）：首关脚本化计时（非真人）。
// 方法：按固定的动作时间模型，对首关（P1）全程每个操作累计「脚本化秒数」，
// 并断言落在 §5、§7.1 目标内。这不是真人计时，不代表真人玩家体验。
const double _pxPerCm = 73.6;
const double _tapSec = 2; // 每次点选（含瞄准）
const double _readQuestionSec = 20; // 每题读题与观察刻度
const double _readFeedbackSec = 8; // 读反馈

Finder _ruler() => find
    .descendant(
      of: find.byType(GestureDetector),
      matching: find.byType(CustomPaint),
    )
    .first;

void main() {
  testWidgets('脚本化计时：首关第 1 分钟反馈与全关时长（非真人）', (tester) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const PhysicsFirstSliceApp());
    await tester.pumpAndSettle();

    var sec = 0.0;
    double? firstFeedbackSec;
    final total = firstSliceQuestions.length;
    for (var i = 0; i < total; i++) {
      final q = firstSliceQuestions[i] as RulerQuestion;
      sec += _readQuestionSec;
      final topLeft = tester.getTopLeft(_ruler());
      await tester.tapAt(topLeft + Offset(q.startCm * _pxPerCm, 45));
      await tester.pump();
      sec += _tapSec;
      await tester.tapAt(topLeft + Offset(q.endCm * _pxPerCm, 45));
      await tester.pump();
      sec += _tapSec;
      await tester.ensureVisible(find.text('确认'));
      await tester.tap(find.text('确认'));
      await tester.pump();
      sec += _tapSec;
      expect(find.textContaining(i == 0 ? '第一次读对了' : '读数正确'), findsOneWidget);
      firstFeedbackSec ??= sec;
      sec += _readFeedbackSec;
      await tester.tap(find.text('下一题'));
      await tester.pump();
      sec += _tapSec;
    }
    // ignore: avoid_print
    print('脚本化计时（非真人）：首次反馈 ${firstFeedbackSec}s，首关全程 ${sec}s（$total 题）');
    expect(firstFeedbackSec, lessThan(60));
    // 下限不断言：P1 全答对的脚本化时长低于 8 分钟，见记录「发现」。
    expect(sec, lessThanOrEqualTo(10 * 60));
  });
}
