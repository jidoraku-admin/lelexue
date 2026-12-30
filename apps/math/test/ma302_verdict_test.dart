// MA-302：玩法页答错的统一外观——✗ 标记 + 红色边，对了是 ✓；答错后「回去看讲解」在屏内。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/find_angle_judge.dart';
import 'package:lelexue_math/build/find_angle_page.dart';
import 'package:lelexue_math/build/math_verdict.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('MathVerdict：对是 ✓、错是 ✗，不只靠颜色', (t) async {
    await t.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              MathVerdict(ok: true, child: Text('摆对啦')),
              MathVerdict(ok: false, child: Text('再对一对')),
            ],
          ),
        ),
      ),
    );
    expect(find.text('✓'), findsOneWidget);
    expect(find.text('✗'), findsOneWidget);
    expect(find.text('再对一对'), findsOneWidget);
  });

  final items = parseFindAngleItems(
    File('assets/pep/g3a/data/math-g3-unit05-find-angle-items.json')
        .readAsStringSync(),
  );
  for (final size in const [Size(1280, 800), Size(360, 640)]) {
    testWidgets('${size.width.toInt()}×${size.height.toInt()} 找角答错：✗ 在，回去看讲解在屏内', (t) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: FindAnglePracticePage(items: items, onBackToLearn: () {}),
          ),
        ),
      );
      // 先拼出活动角（点按钮到目标），再什么都不选就检查 → 答错。
      final goal = find.byKey(const Key('find-angle-tool-goal'));
      var text = (t.widget(goal) as Text).data!;
      final more = text.contains('比直角小')
          ? 'find-angle-tool-less'
          : 'find-angle-tool-more';
      for (var i = 0; i < 10 && !text.startsWith('拼出来了'); i++) {
        await t.ensureVisible(find.byKey(Key(more)));
        await t.tap(find.byKey(Key(more)));
        await t.pump();
        text = (t.widget(goal) as Text).data!;
      }
      await t.ensureVisible(find.byKey(const Key('find-angle-check')));
      await t.tap(find.byKey(const Key('find-angle-check')));
      await t.pumpAndSettle();
      expect(find.byKey(const Key('verdict-wrong')), findsOneWidget);
      expect(find.text('✗'), findsOneWidget);
      final learn = find.byKey(const Key('find-angle-learn'));
      expect(learn, findsOneWidget);
      final r = t.getRect(learn);
      expect(r.bottom, lessThanOrEqualTo(size.height));
      expect(r.top, greaterThanOrEqualTo(0));
    });
  }
}
