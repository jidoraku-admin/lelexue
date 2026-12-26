import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/ui/en_tile.dart';
import 'package:lelexue_english/ui/spell_pad.dart';

// 测试用：看图拼词（SpellPad）出现时，按字母顺序点牌；否则返回 false，由调用方点选项。
bool spellPadShown() =>
    find.byKey(const ValueKey('spell-pad')).evaluate().isNotEmpty;

Finder _tiles() => find.byWidgetPredicate(
  (w) =>
      w is EnTile &&
      (w.key as ValueKey?)?.value.toString().startsWith('spell-tile-') == true,
);

/// 点一张错牌（不是下一个要点的字母）。
Future<void> spellTapWrong(WidgetTester tester, [String? _]) async {
  final word = tester.widget<SpellPad>(find.byType(SpellPad)).word;
  final slots = find.byWidgetPredicate(
    (w) =>
        w is Container &&
        (w.key as ValueKey?)?.value.toString().startsWith('spell-slot-') ==
            true,
  );
  final next = slots.evaluate().length; // 仅用于确保存在
  assert(next > 0);
  final w = word.toLowerCase();
  // 第一张可点、且字母不等于 w 里「尚未拼的第一个字母」的牌：拼之前下一个字母就是 w[0]。
  for (final e in _tiles().evaluate()) {
    final tile = e.widget as EnTile;
    if (tile.onTap != null && tile.label != w[0]) {
      await tester.tap(find.byWidget(tile));
      await tester.pump(const Duration(milliseconds: 100));
      return;
    }
  }
}

/// 按顺序点牌拼出 [word]。
Future<void> spellWord(WidgetTester tester, [String? _]) async {
  final word = tester.widget<SpellPad>(find.byType(SpellPad)).word;
  for (final ch in word.toLowerCase().split('')) {
    EnTile? hit;
    for (final e in _tiles().evaluate()) {
      final tile = e.widget as EnTile;
      if (tile.onTap != null && tile.label == ch) {
        hit = tile;
        break;
      }
    }
    expect(hit, isNotNull, reason: '找不到字母牌 $ch');
    await tester.tap(find.byWidget(hit!));
    await tester.pump(const Duration(milliseconds: 100));
  }
}
