// MA-184：Unit01 基础练习「再玩一组」后结算页只算本轮；0 分页也有「这一局学到了什么」。
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/math_settlement.dart';
import 'package:lelexue_math/unit01/judge.dart';
import 'package:lelexue_math/unit01/unit01_page.dart';
import 'package:material_ui/material_ui.dart';

final _items = [
  for (var i = 1; i <= 2; i++)
    Unit01Item(
      id: 'math.g3.v1.u01.k00$i',
      game: 'other_game',
      prompt: '第$i题',
      answer: '对',
      distractors: const ['错'],
      hint: '视视：第$i题的讲解。',
    ),
];

Future<void> _play(WidgetTester t, String choice) async {
  for (var i = 0; i < 2; i++) {
    await t.tap(find.byKey(Key('option-$choice')));
    await t.pump();
    await t.tap(
      find.text('下一题').evaluate().isNotEmpty
          ? find.text('下一题')
          : find.text('我知道了'),
    );
    await t.pumpAndSettle();
  }
}

void main() {
  testWidgets('第 2 轮 0/2 显示本轮 0/2、讲解列表，不写「学会了」', (t) async {
    t.view.physicalSize = const Size(800, 1200);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MathStepFlow(
            isLast: false,
            onNext: () {},
            child: Unit01Page(items: _items, showConcepts: false),
          ),
        ),
      ),
    );
    await _play(t, '对');
    expect(find.text('本轮答对 2 / 2 题'), findsOneWidget);
    await t.tap(find.text('再玩一组'));
    await t.pumpAndSettle();
    await _play(t, '错');
    expect(find.text('本轮答对 0 / 2 题'), findsOneWidget);
    expect(find.textContaining('一次答对 0 / 2'), findsOneWidget);
    expect(find.textContaining('这一单元你学会了'), findsNothing);
    expect(find.text('本次学会了 0 个知识点'), findsNothing);
    expect(find.textContaining('这一局学到了什么'), findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/ma184_unit01_round2_zero.png'),
    );
  });

  for (final size in const [Size(390, 844), Size(360, 640)]) {
    testWidgets(
      '网页窄屏 ${size.width.toInt()}×${size.height.toInt()}：第 2 轮 0/2 结算页无溢出',
      (t) async {
        t.view.physicalSize = size;
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        await t.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: MathStepFlow(
                isLast: false,
                onNext: () {},
                child: Unit01Page(items: _items, showConcepts: false),
              ),
            ),
          ),
        );
        await _play(t, '对');
        // 手机矮屏：「再玩一组」和结算内容同在一个滚动区里（MA-300），先滚到可见再点。
        await t.ensureVisible(find.text('再玩一组'));
        await t.pumpAndSettle();
        await t.tap(find.text('再玩一组'));
        await t.pumpAndSettle();
        await _play(t, '错');
        expect(find.text('本轮答对 0 / 2 题'), findsOneWidget);
        expect(find.textContaining('这一局学到了什么'), findsOneWidget);
        expect(t.takeException(), isNull);
      },
    );
  }
}
