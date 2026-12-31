import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/data/unit_repository.dart';
import 'package:lelexue_english/domain/english_game_adapter.dart';
import 'package:lelexue_english/ui/frog_pond_game_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart' show Mascot;

/// EN-T-325：青蛙吃虫冒烟——390、1280 宽能打开、不空白，
/// 点开始后按中文提示逐个点中正确荷叶，凑够目标数玩到结算页。
/// 每个文件只放一个用例：同文件内多个用例共用 rootBundle 缓存，资源会偶发读不到。
const _unit = 'assets/data/pep/unit1.json';

void main() {
  SpeechPlayer.enabled = false;
  testWidgets('青蛙吃虫：390、1280 宽能玩到结算页', (tester) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.devicePixelRatio = 1;
    final unit = (await tester.runAsync(
      () => const UnitRepository().load(_unit),
    ))!;
    final items = wordsToItems(unit.words);

    for (final width in [390.0, 1280.0]) {
      tester.view.physicalSize = Size(width, 900);
      await tester.pumpWidget(
        MaterialApp(
          key: ValueKey(width),
          home: const FrogPondGamePage(assetPath: _unit, seed: 1),
        ),
      );
      final start = find.text('开始');
      for (var i = 0; i < 40 && start.evaluate().isEmpty; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 200)),
        );
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(start, findsOneWidget, reason: '$width 整屏空白：没有玩法说明');
      await tester.tap(start);
      await tester.pump();

      final again = find.textContaining('一组');
      var guard = 0;
      while (again.evaluate().isEmpty && guard++ < 30) {
        final title = tester
            .widgetList<Text>(find.byType(Text))
            .map((t) => t.data ?? '')
            .firstWhere((s) => s.startsWith('找：'), orElse: () => '');
        expect(title, isNotEmpty, reason: '$width 没有提示词');
        final label = title.substring(2);
        String progress() => tester
            .widgetList<Text>(find.byType(Text))
            .map((t) => t.data ?? '')
            .firstWhere((s) => s.startsWith('分数'), orElse: () => '');
        final before = progress();
        // 不同单词可能同一个中文提示（如 goodbye / bye）：逐个试到进度变化为止。
        final pads = items
            .where(
              (w) =>
                  w.label == label &&
                  find.byKey(ValueKey('pad-${w.id}')).evaluate().isNotEmpty,
            )
            .toList();
        expect(pads, isNotEmpty, reason: '$width 荷叶上没有 $label 的正确答案');
        for (final w in pads) {
          await tester.tap(find.byKey(ValueKey('pad-${w.id}')));
          await tester.pump(const Duration(milliseconds: 100));
          expect(tester.takeException(), isNull, reason: '$width');
          if (progress() != before) break;
        }
      }
      expect(again, findsOneWidget, reason: '$width 没有到结算页');
      expect(find.byType(Mascot), findsOneWidget, reason: '$width 没有乐乐');
      expect(find.byIcon(Icons.star_rounded), findsWidgets);
      expect(find.text('回到课'), findsOneWidget);
      expect(find.text('这一局学到了什么'), findsOneWidget);
      // 收掉 toast 定时器。
      await tester.pump(const Duration(seconds: 1));
    }
  });
}
