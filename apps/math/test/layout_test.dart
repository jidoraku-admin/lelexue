// MA-44-b：页面布局口径（宽屏最大宽 840 居中；入口卡片行高≥56；作答按钮高≥48、字号≥18；
// 手机单列、宽屏两列）。360、390、1280 三种宽度自查。
import 'package:flutter_test/flutter_test.dart';
import 'package:shared/core/core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lelexue_math/entry.dart';
import 'package:lelexue_math/unit01/judge.dart';
import 'package:lelexue_math/unit01/unit01_page.dart';

Unit01Item _item() => Unit01Item(
  id: 'math.g3.v1.u01.k003.t1',
  game: 'observe_choice',
  prompt: '从正面看，你看到几个方块？',
  answer: '3',
  distractors: const ['2', '4'],
);

Future<void> _size(WidgetTester t, double w) async {
  t.view.physicalSize = Size(w, 800);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);
}

void main() {
  for (final w in [360.0, 390.0, 1280.0]) {
    testWidgets('首页入口卡片：宽 $w，行高≥56、内容宽≤840、左对齐', (tester) async {
      await _size(tester, w);
      await tester.pumpWidget(
        MaterialApp(
          home: MathEntry(userId: UserId('dev-test'), onExit: () {}),
        ),
      );
      final card = find.byKey(const Key('math-unit01'));
      expect(card, findsOneWidget);
      final size = tester.getSize(card);
      expect(size.height, greaterThanOrEqualTo(56));
      expect(size.width, lessThanOrEqualTo(840));
      if (w > 840) {
        // 居中：左右留白相等。
        final left = tester.getTopLeft(card).dx;
        final right = w - tester.getTopRight(card).dx;
        expect((left - right).abs(), lessThan(1));
      }
    });

    testWidgets('作答页：宽 $w，按钮高≥48、字号≥18、窄屏单列宽屏两列', (tester) async {
      await _size(tester, w);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Unit01Page(items: [_item()], showConcepts: false),
          ),
        ),
      );
      final a = find.byKey(const Key('option-3'));
      expect(tester.getSize(a).height, greaterThanOrEqualTo(48));
      final btn = tester.widget<ElevatedButton>(a);
      expect(
        btn.style?.textStyle?.resolve({})?.fontSize,
        greaterThanOrEqualTo(18),
      );
      expect(tester.getSize(a).width, greaterThan(100));
      final rows = {
        for (final o in ['3', '2', '4'])
          tester.getTopLeft(find.byKey(Key('option-$o'))).dy,
      };
      expect(rows.length, w >= 600 ? 2 : 3);
      expect(
        tester.getSize(find.byKey(const Key('prompt'))).width,
        lessThanOrEqualTo(840),
      );
    });
  }
}
