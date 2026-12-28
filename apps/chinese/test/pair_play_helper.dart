import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// CH-211：字音连线并入「配对消除」后，各入口测试共用的玩法：
/// 按配对 id 逐对点「拖字卡」再点「拼音」，每组做完点「下一组」，直到结算页。
Future<void> playPairEliminate(WidgetTester t, Iterable<String> ids) async {
  for (final id in ids) {
    final pick = find.byKey(ValueKey('pair-pick-$id'));
    if (pick.evaluate().isEmpty) continue; // 上一组已清掉
    await t.tap(pick);
    await t.pump();
    await t.tap(find.byKey(ValueKey('pair-tap-$id')));
    await t.pumpAndSettle();
    final next = find.byKey(const ValueKey('pair-next-group'));
    if (next.evaluate().isNotEmpty) {
      await t.tap(next);
      await t.pumpAndSettle();
    }
  }
}
