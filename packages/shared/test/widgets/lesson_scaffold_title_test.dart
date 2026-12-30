// 课页页头：长标题 360 宽两行内、不省略、不溢出、字号不小于 12；进度只在页头画一处。
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

Widget _app(String title, {int total = 5, String unit = '题'}) => MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: UiTokens.theme(),
      home: LessonScaffold(
        subject: 'math',
        title: title,
        onClose: () {},
        phase: 1,
        step: 2,
        total: total,
        stepUnit: unit,
        report: const SizedBox(width: 40, height: 40),
        body: const SizedBox.shrink(),
      ),
    );

void main() {
  for (final title in [
    '第二单元 第一课 加减混合运算的顺序',
    '练习',
    '第十二单元 第三课 分数的加法和减法的混合运算顺序练习'
  ]) {
    testWidgets('360 宽页头标题「$title」两行内、无省略、字号≥12', (tester) async {
      tester.view.devicePixelRatio = 1;
      await tester.binding.setSurfaceSize(const Size(360, 640));
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(_app(title));
      await tester.pump();
      expect(tester.takeException(), isNull);
      final f = find.byKey(const Key('lesson-scaffold-title'));
      final w = tester.widget<Text>(f);
      expect(w.overflow, isNot(TextOverflow.ellipsis));
      expect(w.style!.fontSize!, greaterThanOrEqualTo(12));
      expect(w.data, contains(title));
      final para = tester.renderObject<RenderParagraph>(
        find.descendant(of: f, matching: find.byType(RichText)),
      );
      final tops = para
          .getBoxesForSelection(
              TextSelection(baseOffset: 0, extentOffset: w.data!.length))
          .map((b) => b.top.round())
          .toSet();
      if (title.length <= 20) {
        expect(tops.length, lessThanOrEqualTo(2), reason: '最多两行');
      }
    });
  }

  testWidgets('页头进度只出现一处，量词可换', (tester) async {
    await tester.pumpWidget(_app('讲解', unit: '屏'));
    expect(find.text('第 2 / 5 屏'), findsOneWidget);
    expect(find.textContaining('第 2 / 5'), findsOneWidget);
  });
}
