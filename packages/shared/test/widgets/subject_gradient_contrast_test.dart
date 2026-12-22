import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared/widgets/lx_ui.dart';

double _ratio(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final hi = la > lb ? la : lb;
  final lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  test('学科渐变两端与白字对比度 ≥ 4.5（S-65-b）', () {
    for (final e in LxColors.subjectGradients.entries) {
      for (final c in e.value) {
        expect(
          _ratio(Colors.white, c),
          greaterThanOrEqualTo(4.5),
          reason: e.key,
        );
      }
    }
  });

  test('学科色在自身 10% 浅底上（学练闯已完成标签）≥ 4.5', () {
    for (final s in LxColors.subjectGradients.keys) {
      final bg = Color.alphaBlend(LxColors.subjectTint(s), Colors.white);
      expect(
        _ratio(LxColors.subjectColor(s), bg),
        greaterThanOrEqualTo(4.5),
        reason: s,
      );
    }
  });

  test('学/练/闯未选中与已完成标签文字色在白底与页面底浅底上 ≥ 4.5（S-66-c）', () {
    for (final s in LxColors.subjectGradients.keys) {
      final t = LxColors.subjectTextColor(s);
      final tint = Color.alphaBlend(
        LxColors.subjectTint(s),
        LxColors.background,
      );
      expect(_ratio(t, Colors.white), greaterThanOrEqualTo(4.5), reason: s);
      expect(_ratio(t, tint), greaterThanOrEqualTo(4.5), reason: s);
    }
  });
}
