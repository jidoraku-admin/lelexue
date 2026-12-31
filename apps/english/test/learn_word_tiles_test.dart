import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/domain/learn_script.dart';
import 'package:lelexue_english/ui/learn_flow_page.dart';
import 'package:material_ui/material_ui.dart';

/// 词图屏：每个词一块「图＋词按钮」，五个词五张图（含 arm），点图也发音；
/// 宽屏左图右文，右栏字放大。
void main() {
  setUp(() => SpeechPlayer.enabled = false);

  Future<void> openScreen(WidgetTester t, double w, double h, int next) async {
    t.view.physicalSize = Size(w, h);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final scripts = parseLearnScripts(
      File('assets/learn/pep/unit1.json').readAsStringSync(),
    );
    await t.pumpWidget(MaterialApp(home: LearnFlowPage(script: scripts[1]!)));
    await t.pump();
    for (var i = 0; i < next; i++) {
      await t.ensureVisible(find.byKey(const Key('learn-next')));
      await t.tap(find.byKey(const Key('learn-next')));
      await t.pump();
    }
  }

  for (final size in [const Size(360, 740), const Size(1905, 900)]) {
    testWidgets('u1-a 第 4 屏：五个词五张图，arm 在内（${size.width.toInt()} 宽）', (t) async {
      await openScreen(t, size.width, size.height, 3);
      for (final w in ['ear', 'eye', 'mouth', 'hand', 'arm']) {
        expect(find.byKey(Key('learn-tile-pic-$w')), findsOneWidget, reason: w);
      }
      // 词按钮在自己的图下面（同一列，按钮在图下方）
      final pic = t.getRect(find.byKey(const Key('learn-tile-pic-arm')));
      final btn = t.getRect(
        find.descendant(
          of: find.byKey(const Key('learn-word-tiles')),
          matching: find.text('arm'),
        ),
      );
      expect(btn.top, greaterThan(pic.bottom - 1));
      expect((btn.center.dx - pic.center.dx).abs(), lessThan(2));
    });
  }

  testWidgets('宽屏右栏正文字号放大到 22 以上', (t) async {
    await openScreen(t, 1905, 900, 3);
    final txt = t.widget<Text>(find.textContaining('ear 是耳朵'));
    expect(txt.style!.fontSize, greaterThanOrEqualTo(22));
  });
}
