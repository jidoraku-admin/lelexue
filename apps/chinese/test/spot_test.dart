import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/data/spot_items.dart';
import 'package:lelexue_chinese/domain/spot_session.dart';
import 'package:lelexue_chinese/ui/spot_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/game_kit/game_kit.dart';
import 'package:shared/widgets/widgets.dart' show SettlementPanel;

import 'volume_paths.dart';

List<SpotPassage> _load() => parseSpotItems(
  jsonDecode(
    File('$testVolumeDir/chinese-g3a-spot-items.json').readAsStringSync(),
  ) as Map<String, dynamic>,
);

void main() {
  test('数据：1–8 单元都有短文，错字位置与选项自洽，每篇 1–2 个错字', () {
    final all = _load();
    expect({for (final p in all) p.unit}, {1, 2, 3, 4, 5, 6, 7, 8});
    expect(all.length, 40);
    for (final p in all) {
      expect(p.errors.length, inInclusiveRange(1, 2));
      for (final e in p.errors) {
        expect(e.options.length, 3);
        expect(e.right == e.wrong, isFalse);
      }
    }
  });

  test('CH-166：改错选项洗牌，集合不变、固定种子可复现、正确字不再全在第 1 位', () {
    final pos = <int>[];
    for (final p in _load()) {
      final s = SpotSession(p, (_) {});
      for (final e in p.errors) {
        final sh = s.shuffledOptions(e);
        expect(sh.toSet(), e.options.toSet());
        expect(sh.length, e.options.length);
        expect(s.shuffledOptions(e), sh);
        pos.add(sh.indexOf(e.right));
      }
    }
    expect(pos.where((i) => i == 0).length, lessThan(pos.length * 0.6));
    expect(pos.toSet().length, greaterThan(1));
  });

  test('会话：点对错字→选对改正完成；点非错字或选错只上报不推进', () {
    final p = _load().first;
    final log = <GameAnswer>[];
    final s = SpotSession(p, log.add);
    final other = [for (var i = 0; i < s.length; i++) i]
        .firstWhere((i) => !p.errors.any((e) => e.at == i));
    expect(s.tap(other), SpotTap.notError);
    for (final e in p.errors) {
      expect(s.tap(e.at), SpotTap.pick);
      final wrong = e.options.firstWhere((o) => o != e.right);
      expect(s.choose(wrong), SpotFix.wrongFix);
      expect(s.choose(e.right), SpotFix.fixed);
      expect(s.charAt(e.at), e.right);
    }
    expect(s.isComplete, isTrue);
    expect(log.where((a) => !a.correct).length, 1 + p.errors.length);
  });

  testWidgets('页面：改完一篇进结算', (t) async {
    final p = _load().firstWhere((e) => e.errors.length == 1);
    await t.pumpWidget(
      MaterialApp(
        home: SpotPage(passages: [p], onAnswer: (_) {}, onExit: () {}),
      ),
    );
    final e = p.errors.first;
    await t.tap(find.byKey(ValueKey('spot-char-${e.at}')));
    await t.pump();
    await t.tap(find.byKey(ValueKey('spot-opt-${e.right}')));
    await t.pump();
    // 回归（CH-131 排查空胶囊）：按钮上必须有文字。
    final label = find.descendant(
      of: find.byKey(const ValueKey('spot-next')),
      matching: find.byType(Text),
    );
    expect(label, findsOneWidget);
    expect(t.widget<Text>(label).data, '完成');
    await t.tap(find.byKey(const ValueKey('spot-next')));
    await t.pump();
    expect(find.byKey(const ValueKey('spot-result')), findsOneWidget);
  });

  testWidgets('结算页：改错一次后用共通结算页（零星、乐乐想一想）、按钮有字，附 golden（CH-139）', (t) async {
    final p = _load().firstWhere((e) => e.errors.length == 1);
    var back = 0;
    await t.binding.setSurfaceSize(const Size(480, 900));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(
      MaterialApp(
        home: SpotPage(passages: [p], onAnswer: (_) {}, onExit: () => back++),
      ),
    );
    final e = p.errors.first;
    await t.tap(find.byKey(ValueKey('spot-char-${e.at}')));
    await t.pump();
    final wrong = e.options.firstWhere((o) => o != e.right);
    await t.tap(find.byKey(ValueKey('spot-opt-$wrong')));
    await t.pump();
    await t.tap(find.byKey(ValueKey('spot-opt-${e.right}')));
    await t.pump();
    await t.tap(find.byKey(const ValueKey('spot-next')));
    await t.pump();
    expect(find.byType(SettlementPanel), findsOneWidget);
    expect(find.text('这一局学到了什么'), findsOneWidget);
    expect(find.text('再玩一组'), findsOneWidget);
    expect(find.text('回到课'), findsOneWidget);
    expect(find.text('别灰心，再来一次'), findsNothing); // CH-198：做完一组传 completed: true
    await expectLater(
      find.byType(SettlementPanel),
      matchesGoldenFile('goldens/ch139_spot_settlement.png'),
    );
    await t.tap(find.text('回到课'));
    expect(back, 1);
    await t.tap(find.text('再玩一组'));
    await t.pump();
    expect(find.byKey(const ValueKey('spot-result')), findsNothing);
  });
}
