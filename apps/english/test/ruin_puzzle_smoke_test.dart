import 'package:flutter/services.dart' show CachingAssetBundle, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/ui/ruin_puzzle_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart' show Mascot;

/// EN-T-325：拼修复（R7）冒烟——390、1280 宽能打开、不空白，
/// 用单元数据把碎片逐块点选换位拼对，玩到结算页并显示结果。
const _unit = 'assets/data/pep/unit1.json';

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 25; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 200)),
    );
    await tester.pump(const Duration(milliseconds: 100));
    if (find.byType(ReorderableListView).evaluate().isNotEmpty) break;
  }
}

Finder _tile(int i) => find.byKey(ValueKey('sort-c$i'));

/// 当前自上而下的碎片序号。
List<int> _order(WidgetTester tester) {
  final tops = <int, double>{};
  for (var i = 0; i < 12; i++) {
    final f = _tile(i);
    if (f.evaluate().isNotEmpty) tops[i] = tester.getTopLeft(f).dy;
  }
  return tops.keys.toList()..sort((a, b) => tops[a]!.compareTo(tops[b]!));
}

void main() {
  SpeechPlayer.enabled = false;
  setUp(() => (rootBundle as CachingAssetBundle).clear());
  for (final width in [390.0, 1280.0]) {
    testWidgets('拼修复：${width.toInt()} 宽能打开、玩到结算页', (tester) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        const MaterialApp(home: RuinPuzzlePage(assetPath: _unit)),
      );
      await _settle(tester);
      expect(tester.takeException(), isNull);
      expect(
        find.byType(ReorderableListView),
        findsOneWidget,
        reason: '整屏空白：没有碎片',
      );
      expect(find.text('检查'), findsOneWidget);

      final result = find.byKey(const ValueKey('ruin-puzzle-result'));
      var guard = 0;
      while (result.evaluate().isEmpty && guard++ < 10) {
        // 选择排序：把第 k 块碎片点选换到第 k 个位置。
        final n = _order(tester).length;
        for (var k = 0; k < n; k++) {
          final order = _order(tester);
          if (order[k] == k) continue;
          await tester.tap(_tile(order[k]));
          await tester.pump();
          await tester.tap(_tile(k));
          await tester.pump();
        }
        await tester.tap(find.text('检查'));
        await tester.pump();
        expect(
          find.byKey(const ValueKey('ruin-puzzle-notice')),
          findsOneWidget,
        );
        await tester.tap(find.byKey(const ValueKey('ruin-puzzle-next')));
        await tester.pump();
      }
      expect(tester.takeException(), isNull);
      expect(result, findsOneWidget);
      expect(find.textContaining('一组'), findsOneWidget);
      // EN-T-400：统一结算页有乐乐、星级、下一步。
      expect(find.byType(Mascot), findsOneWidget);
      expect(find.byIcon(Icons.star_rounded), findsWidgets);
      expect(find.text('回到课'), findsOneWidget);
      expect(find.text('这一局学到了什么'), findsOneWidget);
    });
  }
}
