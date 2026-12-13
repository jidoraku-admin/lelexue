// PH-306 视觉健康（0043 第 2 条）：字幕与背景对比度 ≥ 4.5:1（WCAG AA）（Refs #2859）。
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/story/frost_story.dart';
import 'package:lelexue_physics/story/race_story.dart';

double _lum(Color c) {
  double f(double v) => v <= 0.03928 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * f(c.r) + 0.7152 * f(c.g) + 0.0722 * f(c.b);
}

double _ratio(Color a, Color b) {
  final l1 = _lum(a), l2 = _lum(b);
  return (max(l1, l2) + 0.05) / (min(l1, l2) + 0.05);
}

void main() {
  testWidgets('雾凇工坊 4 段字幕文字与底色对比度 ≥ 4.5', (t) async {
    for (final s in frostStory) {
      for (final sh in s.shots) {
        await t.pumpWidget(MaterialApp(home: Scaffold(body: StoryShotView(shot: sh))));
        final text = t.widget<Text>(find.text(sh.subtitle));
        final fg = text.style!.color!;
        final bg = t
            .widgetList<Container>(find.byType(Container))
            .map((c) => c.color)
            .whereType<Color>()
            .first;
        expect(_ratio(fg, bg), greaterThanOrEqualTo(4.5), reason: sh.state);
        expect(text.style!.fontSize!, greaterThanOrEqualTo(16), reason: sh.state);
      }
    }
  });
}
