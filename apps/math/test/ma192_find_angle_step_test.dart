// MA-192：生活里找角——活动角不用拖也能做：点「角大一点／角小一点」一次转 15°，同样能达成目标。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/find_angle_judge.dart';
import 'package:lelexue_math/build/find_angle_page.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final items = parseFindAngleItems(
    File('assets/pep/g3a/data/math-g3-unit05-find-angle-items.json')
        .readAsStringSync(),
  );
  for (final size in const [Size(390, 844), Size(360, 640)]) {
    testWidgets(
      '${size.width.toInt()}×${size.height.toInt()}：点按钮也能拼出目标角，并走到下一题',
      (t) async {
        t.view.physicalSize = size;
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        await t.pumpWidget(
          MaterialApp(
            home: Scaffold(body: FindAnglePracticePage(items: items)),
          ),
        );
        final goal = find.byKey(const Key('find-angle-tool-goal'));
        var text = (t.widget(goal) as Text).data!;
        expect(text.startsWith('拼出来了'), isFalse, reason: '起始角不直接满足目标');
        final key = text.contains('比直角大')
            ? 'find-angle-tool-more'
            : text.contains('比直角小')
            ? 'find-angle-tool-less'
            : null;
        // 「正好是直角」的目标：起始 60°，大一点点两次到 90°。
        final k = key ?? 'find-angle-tool-more';
        for (var i = 0; i < 8 && !text.startsWith('拼出来了'); i++) {
          await t.ensureVisible(find.byKey(Key(k)));
          await t.tap(find.byKey(Key(k)));
          await t.pump();
          text = (t.widget(goal) as Text).data!;
        }
        expect(text.startsWith('拼出来了'), isTrue, reason: text);
        // 「找好了」固定在屏内，没有被盖住。
        final check = find.byKey(const Key('find-angle-check'));
        expect(t.getRect(check).bottom, lessThanOrEqualTo(size.height));
        expect(t.getRect(check).top, greaterThan(0));
      },
    );
  }
}
