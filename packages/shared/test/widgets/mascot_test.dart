import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared/widgets/mascot.dart';

void main() {
  test('注册表齐全：6 姿势、5 科、标志、空状态、出错', () {
    expect(LxBrandAssets.mascot.length, MascotPose.values.length);
    expect(LxBrandAssets.subject.keys.toSet(),
        {'english', 'math', 'chinese', 'physics', 'chemistry'});
    expect(LxBrandAssets.all.length, 6 + 5 + 3);
  });

  test('每个资源文件存在、是合法 SVG、无文字与动画（0043）', () {
    for (final path in LxBrandAssets.all) {
      final f = File(path);
      expect(f.existsSync(), isTrue, reason: path);
      final s = f.readAsStringSync();
      expect(s.contains('<svg'), isTrue, reason: path);
      expect(s.contains('<text'), isFalse, reason: '$path 不得含 <text>');
      expect(s.contains('<animate'), isFalse, reason: '$path 不得含动画');
    }
  });

  testWidgets('每个姿势都能加载并渲染', (tester) async {
    for (final pose in MascotPose.values) {
      await tester.pumpWidget(Directionality(
          textDirection: TextDirection.ltr, child: Mascot(pose, size: 80)));
      await tester.pumpAndSettle();
      expect(find.byType(SvgPicture), findsOneWidget, reason: '$pose');
      expect(tester.takeException(), isNull, reason: '$pose');
    }
  });

  testWidgets('五科主插画可加载，未知学科回退吉祥物', (tester) async {
    for (final s in [...LxBrandAssets.subject.keys, 'unknown']) {
      await tester.pumpWidget(Directionality(
          textDirection: TextDirection.ltr, child: SubjectIllustration(s)));
      await tester.pumpAndSettle();
      expect(find.byType(SvgPicture), findsOneWidget, reason: s);
      expect(tester.takeException(), isNull, reason: s);
    }
  });
}
