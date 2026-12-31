// MA-310：闯关里 1～2 题的小关，结算页星数按 mathDareStars（一次过 3 星、错过再做对 2 星，不出 0 星）；
// 非闯关或超过 2 题仍沿用全站口径。
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/math_settlement.dart';
import 'package:lelexue_math/mastery/mastery_tracker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

Future<int> _stars(
  WidgetTester t, {
  required bool dare,
  required int correct,
  required int total,
}) async {
  await t.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: mathSettlementBody(
          firstTryCorrect: correct,
          total: total,
          dare: dare,
        ),
      ),
    ),
  );
  await t.pump();
  return t.widget<LxStars>(find.byType(LxStars)).count;
}

void main() {
  testWidgets('闯关 1 题：一次过 3 星，错过再做对 2 星', (t) async {
    expect(await _stars(t, dare: true, correct: 1, total: 1), 3);
    expect(await _stars(t, dare: true, correct: 0, total: 1), 2);
  });

  testWidgets('闯关 2 题：全对 3 星，错一题 2 星，全错也不出 0 星', (t) async {
    expect(await _stars(t, dare: true, correct: 2, total: 2), 3);
    expect(await _stars(t, dare: true, correct: 1, total: 2), 2);
    expect(await _stars(t, dare: true, correct: 0, total: 2), 2);
  });

  testWidgets('非闯关的 1～2 题小局沿用全站口径（可为 0 星）', (t) async {
    expect(await _stars(t, dare: false, correct: 0, total: 1), 0);
  });

  testWidgets('闯关超过 2 题沿用全站口径', (t) async {
    expect(await _stars(t, dare: true, correct: 0, total: 3), 0);
    expect(await _stars(t, dare: true, correct: 3, total: 3), 3);
  });

  testWidgets('步骤流里 dare:true，玩法页结算 1 题答错后做对也是 2 星', (t) async {
    final tr = MasteryTracker()..record('math.g3.v1.u04.k012', false);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MathStepFlow(
            isLast: false,
            dare: true,
            onNext: () {},
            child: mathSettlement(prefix: 'g', tracker: tr),
          ),
        ),
      ),
    );
    await t.pump();
    expect(t.widget<LxStars>(find.byType(LxStars)).count, 2);
  });

  test('mathDareStarsOverride：只在闯关小关改星', () {
    expect(
      mathDareStarsOverride(dare: false, firstTryCorrect: 0, total: 1),
      isNull,
    );
    expect(
      mathDareStarsOverride(dare: true, firstTryCorrect: 1, total: 4),
      isNull,
    );
    expect(
      mathDareStarsOverride(dare: true, firstTryCorrect: 0, total: 0),
      isNull,
    );
  });
}
