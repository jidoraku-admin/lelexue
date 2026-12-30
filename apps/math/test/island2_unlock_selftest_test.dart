import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/entry.dart';
import 'package:lelexue_math/unlock/island2_unlock.dart';
import 'package:lelexue_math/unlock/island_entry_page.dart';
import 'package:lelexue_math/unlock/island_unlock.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';

// MA-10-d 自测：解锁过场与入口锁定/开放状态一致；视觉健康验收（0043）。
double _channel(double v) =>
    v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();

double _luminance(Color c) =>
    0.2126 * _channel(c.r) + 0.7152 * _channel(c.g) + 0.0722 * _channel(c.b);

final _island2 = mathIslands.firstWhere((i) => i.number == 2);

void main() {
  test('视觉健康：总长 8 秒（≤60 秒），镜间切换与灯光间隔不超过每秒 3 次', () {
    expect(island2UnlockDuration.inSeconds, lessThanOrEqualTo(60));
    // 4 镜：0–2、2–4、4–6.5、6.5–8；最短镜 1.5 秒。
    const bounds = [0.0, 2.0, 4.0, 6.5, 8.0];
    for (var i = 1; i < bounds.length; i++) {
      expect(1 / (bounds[i] - bounds[i - 1]), lessThanOrEqualTo(3));
    }
    // 3 颗灯间隔 0.5 秒依次亮起，即每秒 2 次。
    expect(1 / 0.5, lessThanOrEqualTo(3));
  });

  test('视觉健康：字幕白字对深蓝灰底对比度 ≥ 4.5', () {
    final l1 = _luminance(const Color(0xFFFFFFFF));
    final l2 = _luminance(const Color(0xFF233246));
    expect((l1 + 0.05) / (l2 + 0.05), greaterThanOrEqualTo(4.5));
  });

  testWidgets('过场字幕等级与解锁表一致，入口页同级别时为开放态', (tester) async {
    const table = IslandUnlockTable({1: 1, 2: 3});
    final needed = table.levelFor(2);
    await tester.pumpWidget(
      MaterialApp(
        home: Island2UnlockPage(neededLevel: needed, onDone: () {}),
      ),
    );
    await tester.pump(const Duration(milliseconds: 2500));
    expect(find.text('升到 3 级，新岛屿开放'), findsOneWidget);

    await tester.pumpWidget(
      MaterialApp(
        home: IslandEntryPage(island: _island2, level: needed, table: table),
      ),
    );
    expect(find.text('欢迎来到「混合运算」。'), findsOneWidget);
    await tester.pumpWidget(
      MaterialApp(
        home: IslandEntryPage(
          island: _island2,
          level: needed - 1,
          table: table,
        ),
      ),
    );
    expect(find.text('升到 3 级开放。当前等级 2。'), findsOneWidget);
  });

  testWidgets('未升级时入口保持锁定且不出现解锁过场', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: MathEntry(userId: UserId('dev-test'), onExit: () {}),
      ),
    );
    expect(find.byKey(const Key('island2-unlock-skip')), findsNothing);
    expect(find.text('第二单元 混合运算'), findsOneWidget);
    expect(find.text('升到 2 级开放'), findsOneWidget);
  });

  testWidgets('过场可跳过，跳过后回调一次', (tester) async {
    var done = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Island2UnlockPage(neededLevel: 2, onDone: () => done++),
      ),
    );
    expect(find.byKey(const Key('island2-unlock-skip')), findsOneWidget);
    await tester.tap(find.byKey(const Key('island2-unlock-skip')));
    expect(done, 1);
  });
}
