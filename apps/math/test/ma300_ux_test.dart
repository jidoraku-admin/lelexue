// MA-300 体验统一：结算按钮叫法、下一步带活动名、课行/单元卡文案。
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lelexue_math/build/math_settlement.dart';
import 'back_helper.dart';
import 'package:lelexue_math/layout/math_layout.dart';
import 'package:lelexue_math/units/lesson_pages.dart';

Widget _host(Widget child) => MaterialApp(home: Scaffold(body: child));

void main() {
  test('短名去掉星级括号', () {
    expect(LessonStepKind.apply.shortLabel, '应用挑战');
    expect(LessonStepKind.observe.shortLabel, '基础练习');
    expect(LessonStepKind.net.shortLabel, '展开图折纸盒');
  });

  testWidgets('下一步按钮：有下一活动写「下一步：名字」，最后一步写「完成，回到课」', (t) async {
    final flows = <MathStepFlow>[
      MathStepFlow(onNext: () {}, isLast: false, nextName: '应用挑战', child: const SizedBox()),
      MathStepFlow(onNext: () {}, isLast: false, child: const SizedBox()),
      MathStepFlow(onNext: () {}, isLast: true, child: const SizedBox()),
    ];
    expect(flows[0].nextLabel, '下一步：应用挑战');
    expect(flows[1].nextLabel, '下一步');
    expect(flows[2].nextLabel, '完成，回到课');
    await t.pumpWidget(_host(mathSettlementNextButton(flows[0])));
    expect(find.text('下一步：应用挑战'), findsOneWidget);
  });

  testWidgets('结算页：再来一次、回到课是小字链接，不再有「再玩一组」', (t) async {
    await t.pumpWidget(
      _host(
        mathSettlementBody(
          firstTryCorrect: 2,
          total: 3,
          onReplay: () {},
          onBackToLesson: () {},
          pinActions: false,
        ),
      ),
    );
    expect(find.text('再来一次'), findsOneWidget);
    expect(find.text('再玩一组'), findsNothing);
    expect(find.widgetWithText(TextButton, '回到课'), findsOneWidget);
  });

  testWidgets('页间返回：提示写「返回」，不是英文 Back；首页无上一页时不显示', (t) async {
    await t.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (c) => Scaffold(
            appBar: mathAppBar('首页'),
            body: TextButton(
              onPressed: () => Navigator.of(c).push(
                MaterialPageRoute<void>(
                  builder: (_) => Scaffold(appBar: mathAppBar('第二页')),
                ),
              ),
              child: const Text('进去'),
            ),
          ),
        ),
      ),
    );
    expect(find.byKey(const Key('math-back')), findsNothing);
    await t.tap(find.text('进去'));
    await t.pumpAndSettle();
    expect(find.byTooltip('返回'), findsOneWidget);
    expect(find.byTooltip('Back'), findsNothing);
    await goBack(t);
    await t.pumpAndSettle();
    expect(find.text('进去'), findsOneWidget);
  });
}
