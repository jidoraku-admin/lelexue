import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/main.dart';
import 'package:material_ui/material_ui.dart';

import 'support/ch01_fixture.dart';

// PH-101-c：P1 数据化后的首关流程（widget 测试）。
// 题目来自 assets/pep/g8a/data/ch01-p1-ruler.json；测试视口 800×2400，外框与页面左右各留 16，刻度尺宽 736，1 cm = 73.6 px。
const double _pxPerCm = 73.6;

Finder _ruler() => find
    .descendant(
      of: find.byType(GestureDetector),
      matching: find.byType(CustomPaint),
    )
    .first;

Future<void> _tapRulerCm(WidgetTester tester, double cm) async {
  final topLeft = tester.getTopLeft(_ruler());
  await tester.tapAt(topLeft + Offset(cm * _pxPerCm, 45));
  await tester.pump();
}

Future<void> _answer(WidgetTester tester, double startCm, double endCm) async {
  await _tapRulerCm(tester, startCm);
  await _tapRulerCm(tester, endCm);
  await tester.ensureVisible(find.text('确认'));
  await tester.tap(find.text('确认'));
  await tester.pump();
}

Future<void> _start(WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  await tester.pumpWidget(const PhysicsFirstSliceApp());
  await tester.pumpAndSettle();
}

void main() {
  test('数据化后 P1 全是刻度尺题，题量满足 1★ 规则的最低题数', () {
    final rulers = firstSliceQuestions.whereType<RulerQuestion>().toList();
    expect(rulers.length, firstSliceQuestions.length);
    expect(rulers.length, greaterThanOrEqualTo(5));
  });

  testWidgets('全部答对：逐题推进，结算满足 1★', (tester) async {
    await _start(tester);
    final total = firstSliceQuestions.length;
    for (var i = 0; i < total; i++) {
      expect(find.textContaining('第 ${i + 1} / $total 题'), findsOneWidget);
      final q = firstSliceQuestions[i] as RulerQuestion;
      await _answer(tester, q.startCm, q.endCm);
      expect(find.textContaining(i == 0 ? '第一次读对了' : '读数正确'), findsOneWidget);
      await tester.tap(find.text('下一题'));
      await tester.pump();
    }
    expect(find.textContaining('本关结束：答对 $total / $total'), findsOneWidget);
    expect(find.textContaining('1★ 规则已满足'), findsOneWidget);
  });

  testWidgets('全部答错：灯灯追问分度值，结算未满足 1★', (tester) async {
    await _start(tester);
    final total = firstSliceQuestions.length;
    for (var i = 0; i < total; i++) {
      // 8.5 cm 与任一题的真值都不同（避开刻度尺边缘，边缘点击落在命中区外）。
      await _answer(tester, 0.5, 9.0);
      expect(find.textContaining('这把尺子的分度值是多少'), findsOneWidget);
      await tester.tap(find.text('下一题'));
      await tester.pump();
    }
    expect(find.textContaining('本关结束：答对 0 / $total'), findsOneWidget);
    expect(find.textContaining('未满足 1★ 规则'), findsOneWidget);
  });

  testWidgets('首次作答：两次点选后才出现确认，确认后立即反馈（第 1 分钟反馈）', (tester) async {
    await _start(tester);
    final q = firstSliceQuestions.first as RulerQuestion;
    expect(find.text('确认'), findsNothing);
    await _tapRulerCm(tester, q.startCm);
    expect(find.text('确认'), findsNothing);
    await _tapRulerCm(tester, q.endCm);
    expect(find.text('确认'), findsOneWidget);
    await tester.ensureVisible(find.text('确认'));
    await tester.tap(find.text('确认'));
    await tester.pump();
    expect(find.textContaining('第一次读对了'), findsOneWidget);
    expect(find.text('下一题'), findsOneWidget);
  });
}
