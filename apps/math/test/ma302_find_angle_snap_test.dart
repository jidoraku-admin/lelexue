// MA-302：生活里找角——拖到 144° 这类非 15 倍数的角后，点「角小一点」也能落在 90°。
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/find_angle_judge.dart';
import 'package:lelexue_math/build/find_angle_page.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final items = parseFindAngleItems(
    File('assets/pep/g3a/data/math-g3-unit05-find-angle-items.json')
        .readAsStringSync(),
  );
  for (final size in const [Size(1280, 800), Size(360, 640)]) {
    testWidgets('${size.width.toInt()}×${size.height.toInt()}：先拖到钝角，再点按钮能落在直角', (t) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(
        MaterialApp(home: Scaffold(body: FindAnglePracticePage(items: items))),
      );
      final pad = find.byKey(const Key('find-angle-tool-pad'));
      await t.ensureVisible(pad);
      final r = t.getRect(pad);
      // 顶点在 (40, h-12)；把手指放在约 144° 的方向上（不是 15 的倍数）。
      final v = r.topLeft + Offset(40, r.height - 12);
      final len = r.height - 20;
      final deg = 144 * math.pi / 180;
      final p = v + Offset(len * math.cos(deg), -len * math.sin(deg));
      // 先在画布里按下（60° 方向），再把手指拖到 144° 方向（可以拖出画布）。
      final inside = v + Offset(len * 0.5, -len * 0.8);
      final g = await t.startGesture(inside, kind: PointerDeviceKind.touch);
      await g.moveTo(p);
      await g.up();
      await t.pump();
      expect(
        (t.widget(find.byKey(const Key('find-angle-tool-label'))) as Text).data,
        contains('比直角大'),
      );
      final less = find.byKey(const Key('find-angle-tool-less'));
      var n = 0;
      while (n < 6) {
        final label =
            (t.widget(find.byKey(const Key('find-angle-tool-label'))) as Text)
                .data!;
        if (label.contains('正好是直角')) break;
        await t.ensureVisible(less);
        await t.tap(less);
        await t.pump();
        n++;
      }
      expect(
        (t.widget(find.byKey(const Key('find-angle-tool-label'))) as Text).data,
        '现在这个角：正好是直角',
        reason: '点了 $n 次',
      );
    });
  }
}
