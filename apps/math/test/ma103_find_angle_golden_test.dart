// MA-103⑦：生活里找角——每个选项配生活物品小图，选错检查后圈出（决定 0094：截图 = golden）。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/find_angle_judge.dart';
import 'package:lelexue_math/build/find_angle_page.dart';
import 'package:material_ui/material_ui.dart';

import 'support/find_angle_tool.dart';

void main() {
  testWidgets('生活里找角：选错的角圈出并配物品小图', (t) async {
    final items = parseFindAngleItems(
      File('assets/pep/g3a/data/math-g3-unit05-find-angle-items.json')
          .readAsStringSync(),
    );
    t.view.physicalSize = const Size(900, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(body: FindAnglePracticePage(items: items)),
      ),
    );
    // 第 1 题答案为 a、d；选 b 再检查，b 应被圈出。
    await t.tap(find.byKey(const Key('find-angle-corner-b')));
    await t.pump();
    await doFindAngleTool(t);
    await t.tap(find.byKey(const Key('find-angle-check')));
    await t.pump();
    expect(find.byKey(const Key('find-angle-wrong-b')), findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/ma103_find_angle_wrong_circled.png'),
    );
  });
}
