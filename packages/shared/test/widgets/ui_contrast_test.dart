import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/ui_kit.dart';

double _ratio(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final hi = la > lb ? la : lb;
  final lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  test('正文色与背景对比度 ≥ 4.5:1（0043 第 2 条）', () {
    final scheme = UiTokens.theme().colorScheme;
    expect(_ratio(scheme.onSurface, UiTokens.background),
        greaterThanOrEqualTo(4.5));
    expect(
        _ratio(scheme.primary, UiTokens.background), greaterThanOrEqualTo(4.5));
  });

  test('学科色与背景对比度 ≥ 3:1（图标、进度条）', () {
    for (final e in UiTokens.subjectColors.entries) {
      expect(_ratio(e.value, UiTokens.background), greaterThanOrEqualTo(3),
          reason: e.key);
    }
  });

  test('背景非纯白', () {
    expect(UiTokens.background, isNot(const Color(0xFFFFFFFF)));
  });
}
