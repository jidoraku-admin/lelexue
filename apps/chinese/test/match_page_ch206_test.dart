// CH-206：字音连线 23 对分组、能走到结算、反馈卡「我知道了」完整可点、滚动提示。
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/ui/match_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/game_kit/game_kit.dart';

void main() {
  const n = 23;
  final pairs = [
    for (var i = 0; i < n; i++)
      (
        GameItem(id: 'c$i', prompt: '字$i'),
        GameItem(id: 'c$i', prompt: 'zhuàng$i'),
      ),
  ];

  Future<void> pump(WidgetTester t, Size size) async {
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        home: MatchPage(
          config: MatchConfig(onAnswer: (_) {}, pairs: pairs),
          groupAbove: 14,
        ),
      ),
    );
    await t.pump();
  }

  Future<void> tapPair(WidgetTester t, String id) async {
    await t.ensureVisible(find.byKey(ValueKey('left-$id')));
    await t.tap(find.byKey(ValueKey('left-$id')));
    await t.ensureVisible(find.byKey(ValueKey('right-$id')));
    await t.tap(find.byKey(ValueKey('right-$id')));
    await t.pump();
  }

  testWidgets('23 对分两组，逐组走到结算', (t) async {
    await pump(t, const Size(360, 640));
    expect(find.text('已配对 0 / 23'), findsOneWidget);
    expect(find.byKey(const ValueKey('left-c12')), findsNothing);
    var next = 0;
    for (final g in [12, 11]) {
      for (var i = 0; i < g; i++) {
        await tapPair(t, 'c${next++}');
      }
      if (next < n) {
        await t.tap(find.byKey(const ValueKey('match-next-group')));
        await t.pump();
      }
    }
    expect(find.byKey(const ValueKey('session-result')), findsOneWidget);
  });

  testWidgets('配错后反馈卡的「我知道了」在屏幕内、可点；窗口 360×640', (t) async {
    await pump(t, const Size(360, 640));
    await t.tap(find.byKey(const ValueKey('left-c0')));
    await t.ensureVisible(find.byKey(const ValueKey('right-c1')));
    await t.tap(find.byKey(const ValueKey('right-c1')));
    await t.pump();
    final btn = find.byKey(const ValueKey('feedback-continue'));
    expect(btn, findsOneWidget);
    expect(t.getRect(btn).bottom, lessThanOrEqualTo(640));
    await t.tap(btn);
    await t.pump();
    expect(find.byKey(const ValueKey('feedback-continue')), findsNothing);
  });

  testWidgets('列表比窗口长时出现往下滑提示', (t) async {
    await pump(t, const Size(360, 640));
    await t.pump();
    expect(find.byKey(const ValueKey('match-more-below')), findsOneWidget);
  });

  testWidgets('「我知道了」无障碍矩形与画面矩形一致（偏差 ≤ 2px）', (t) async {
    final h = t.ensureSemantics();
    await pump(t, const Size(360, 640));
    await t.tap(find.byKey(const ValueKey('left-c0')));
    await t.ensureVisible(find.byKey(const ValueKey('right-c1')));
    await t.tap(find.byKey(const ValueKey('right-c1')));
    await t.pump(const Duration(seconds: 1));
    final btn = find.byKey(const ValueKey('feedback-continue'));
    final screen = t.getRect(btn);
    final sem = t.getSemantics(btn);
    var r = sem.rect;
    for (SemanticsNode? n = sem; n != null; n = n.parent) {
      final m = n.transform;
      if (m != null) r = MatrixUtils.transformRect(m, r);
    }
    // ignore: avoid_print
    print('screen=$screen semantics=$r');
    expect((r.top - screen.top).abs(), lessThanOrEqualTo(2));
    expect((r.bottom - screen.bottom).abs(), lessThanOrEqualTo(2));
    h.dispose();
  });
}
