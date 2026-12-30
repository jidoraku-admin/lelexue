// MA-300（选择题组）：手机 360×640 上，点选后要看得见「点了哪个、对不对」，
// 讲解卡与「下一题 / 我知道了」不能藏在屏外。
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/unit01/judge.dart';
import 'package:lelexue_math/unit01/unit01_page.dart';
import 'package:material_ui/material_ui.dart';

Unit01Item _item(String id) => Unit01Item(
  id: id,
  game: 'observe_choice',
  prompt: '从上面看一个杯口朝上的圆柱形水杯，看到的形状是什么样的？请仔细想一想 $id',
  answer: '圆',
  distractors: const ['三角形', '长方形'],
  hint: '视视：从上面往下看杯口，想想杯口的边缘是什么形状，再对照三个选项想一想。',
);

Future<void> _size(WidgetTester t, Size s) async {
  t.view.physicalSize = s;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
}

void main() {
  for (final size in const [Size(360, 640), Size(390, 844), Size(1905, 840)]) {
    final tag = '${size.width.toInt()}×${size.height.toInt()}';

    Future<void> open(WidgetTester t) async {
      await _size(t, size);
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Unit01Page(
              items: [
                _item('math.g3.v1.u01.k001'),
                _item('math.g3.v1.u01.k002'),
              ],
              showConcepts: false,
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
    }

    testWidgets('$tag 答错：选项带 ✗ 标记，讲解卡与「我知道了」在屏内', (t) async {
      await open(t);
      await t.tap(find.byKey(const Key('option-三角形')));
      await t.pumpAndSettle();
      expect(find.text('✗ 三角形'), findsOneWidget);
      final know = t.getRect(find.text('我知道了'));
      expect(know.bottom, lessThanOrEqualTo(size.height), reason: '$know');
      expect(know.top, greaterThanOrEqualTo(0));
    });

    testWidgets('$tag 答对：选项带 ✓ 标记，「下一题」在屏内', (t) async {
      await open(t);
      await t.tap(find.byKey(const Key('option-圆')));
      await t.pumpAndSettle();
      expect(find.text('✓ 圆'), findsOneWidget);
      final next = t.getRect(find.byKey(const Key('math-next-item')));
      expect(next.bottom, lessThanOrEqualTo(size.height), reason: '$next');
      expect(next.top, greaterThanOrEqualTo(0));
      await t.tap(find.byKey(const Key('math-next-item')));
      await t.pumpAndSettle();
      expect(find.text('✓ 圆'), findsNothing, reason: '下一题不带上一题的标记');
    });
  }

  for (final size in const [Size(360, 640), Size(1905, 840)]) {
    final tag = '${size.width.toInt()}×${size.height.toInt()}';
    testWidgets('$tag 结算页：矮屏内容与「再玩一组」在同一滚动区里够得着', (t) async {
      await _size(t, size);
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Unit01Page(
              items: [
                _item('math.g3.v1.u01.k001'),
                _item('math.g3.v1.u01.k002'),
              ],
              showConcepts: false,
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('option-圆')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('math-next-item')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('option-圆')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('math-next-item')));
      await t.pumpAndSettle();
      await t.pumpAndSettle();
      final compact = find.byKey(const Key('math-compact-settlement'));
      if (size.height < 700) {
        expect(compact, findsOneWidget);
        // 滚一下就能看到再玩一组（不是固定区把它挤没了）
        await t.scrollUntilVisible(
          find.text('再来一次'),
          80,
          scrollable: find
              .descendant(of: compact, matching: find.byType(Scrollable))
              .first,
        );
        final r = t.getRect(find.text('再来一次'));
        expect(r.bottom, lessThanOrEqualTo(size.height));
      } else {
        expect(compact, findsNothing);
        expect(find.text('再来一次'), findsOneWidget);
      }
    });
  }
}
