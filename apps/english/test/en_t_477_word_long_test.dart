import 'dart:io';

import 'package:flutter/services.dart' show CachingAssetBundle, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/domain/unit_loader.dart';
import 'package:lelexue_english/domain/word_drag_adapter.dart';
import 'package:lelexue_english/ui/word_drag_page.dart';
import 'package:material_ui/material_ui.dart';

/// EN-T-477：词卡拖拼——①拼之前题干图就看得见（不再是问号）；②长词（grandmother）字槽一行排完不折行。
/// 每个文件只放一个用例：同文件多个用例共用 rootBundle 缓存，资源会偶发读不到。
void main() {
  SpeechPlayer.enabled = false;
  setUp(() => (rootBundle as CachingAssetBundle).clear());

  testWidgets('词卡拖拼：长词一行、拼之前就有图', (tester) async {
    final unit = const UnitLoader().parse(
      File('assets/data/pep/unit2.json').readAsStringSync(),
    );
    // 找一个让 grandmother 排第一题的种子（页面首局取 seed 本身）。
    int? seed;
    for (var s = 0; s < 200 && seed == null; s++) {
      if (wordDragItemsFromUnit(unit, seed: s).first.word == 'grandmother') {
        seed = s;
      }
    }
    expect(seed, isNotNull);
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: WordDragPage(
          assetPath: 'assets/data/pep/unit2.json',
          seed: seed!,
          revealDuration: Duration.zero,
        ),
      ),
    );
    final area = find.byKey(const ValueKey('word-drag-build-area'));
    for (var i = 0; i < 40 && area.evaluate().isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.pump(const Duration(milliseconds: 100));
    // ① 还没拼，图位上不是问号占位。
    expect(find.byIcon(Icons.help_outline), findsNothing);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('word-drag-icon')),
        matching: find.byType(SizedBox),
      ),
      findsWidgets,
    );
    // ② 所有字槽在同一行，且都在屏幕内。
    final slots = find.byWidgetPredicate(
      (w) =>
          w.key is ValueKey<String> &&
          (w.key! as ValueKey<String>).value.startsWith('shadow-s'),
    );
    final n = slots.evaluate().length;
    expect(n, greaterThan(8), reason: '长词应有 9 个以上字槽');
    final ys = <double>{};
    for (var i = 0; i < n; i++) {
      final r = tester.getRect(find.byKey(ValueKey('shadow-s$i')));
      ys.add(r.center.dy.roundToDouble());
      expect(r.left, greaterThanOrEqualTo(0));
      expect(r.right, lessThanOrEqualTo(390));
    }
    expect(ys.length, 1, reason: '长词字槽折成了多行：$ys');
  });
}
