// 手机 360 宽版面：顶栏标题完整、结算页「回到课」不被固定底栏压住。
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/math_settlement.dart';
import 'package:lelexue_math/layout/math_layout.dart';
import 'package:lelexue_math/unit01/judge.dart';
import 'package:lelexue_math/unit01/unit01_page.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart' show LessonBottomBar;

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

void main() {
  testWidgets('360 宽：单元页顶栏标题带「学习工具」胶囊仍完整显示（不省略）', (t) async {
    t.view.physicalSize = const Size(360, 640);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          appBar: mathAppBar('乐乐学 · 数学', actions: [
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ActionChip(
                avatar: const Icon(Icons.lock, size: 16),
                label: const Text('学习工具'),
                onPressed: () {},
              ),
            ),
          ]),
          body: const SizedBox(),
        ),
      ),
    );
    final box = t.renderObject<RenderParagraph>(find.text('乐乐学 · 数学'));
    expect(box.didExceedMaxLines, isFalse);
    final one = TextPainter(
      text: TextSpan(text: '乐乐学 · 数学', style: box.text.style),
      textDirection: TextDirection.ltr,
    )..layout();
    expect(box.size.width, greaterThanOrEqualTo(one.width - 1));
  });

  testWidgets('360×640 结算页：「回到课」整体在屏内，且不与底栏重叠', (t) async {
    t.view.physicalSize = const Size(360, 640);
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
    for (var i = 0; i < 2; i++) {
      await t.tap(find.byKey(const Key('option-错')));
      await t.pump();
      await t.tap(find.text('下一题').evaluate().isNotEmpty
          ? find.text('下一题')
          : find.text('我知道了'));
      await t.pumpAndSettle();
    }
    final bar = t.getRect(find.byType(LessonBottomBar));
    final screen = const Rect.fromLTWH(0, 0, 360, 640);
    for (final label in ['回到课', '再玩一组', '再练一组', '先到这里']) {
      for (final e in find.text(label).evaluate()) {
        final r = t.getRect(find.byWidget(e.widget));
        if (label == '先到这里') continue;
        expect(screen.contains(r.center), isTrue, reason: label);
        if (r.top < bar.top) {
          expect(r.bottom, lessThanOrEqualTo(bar.top + 0.5), reason: '$label 被底栏压住');
        }
      }
    }
    expect(t.takeException(), isNull);
  });
}
