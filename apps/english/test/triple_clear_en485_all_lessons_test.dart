import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart' show CachingAssetBundle, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/domain/triple_clear_adapter.dart';
import 'package:lelexue_english/domain/triple_clear_round.dart';
import 'package:lelexue_english/ui/triple_clear_page.dart';
import 'package:material_ui/material_ui.dart';

// EN-T-485：三合一消除页面——读音牌听两遍后显示单词（静音可玩）、托盘满有持续提示、照手指提示能玩到结算。


Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 25; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 200)),
    );
    await tester.pump(const Duration(milliseconds: 100));
    if (find.byType(Text).evaluate().length > 1) break;
  }
}

TripleClearRound? _twinOf(int unit, int lesson, int seed) {
  final data =
      jsonDecode(File('assets/data/pep/match_clear.json').readAsStringSync())
          as Map<String, dynamic>;
  final pairs = tripleClearFromJson(data, 'unit$unit', lesson: lesson, seed: seed);
  if (pairs == null) return null;
  return TripleClearRound(pairs: pairs, seed: seed, keepOrder: true);
}

// EN-T-485：六个单元×三课，照手指提示都能玩到结算（不死局、静音可玩、全程零失误）。
void main() {
  SpeechPlayer.enabled = false;
  setUp(() => (rootBundle as CachingAssetBundle).clear());

  for (var unit = 1; unit <= 6; unit++) {
    for (var lesson = 1; lesson <= 3; lesson++) {
      testWidgets('U$unit L$lesson 三合一消除能玩到结算', (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final twin = _twinOf(unit, lesson, 0);
        expect(twin, isNotNull, reason: 'U$unit L$lesson 应有三合一数据');
        if (twin == null) return;
        await tester.pumpWidget(
          MaterialApp(
            home: TripleClearPage(
              assetPath: 'assets/data/pep/unit$unit.json',
              lesson: lesson,
            ),
          ),
        );
        await _settle(tester);
        for (var step = 0; step < 90 && !twin.isFinished; step++) {
          final h = twin.hint;
          if (h != null) {
            await tester.tap(find.byKey(ValueKey('triple-clear-card-$h')));
            twin.pick(h);
          } else {
            final s = twin.suggestion!;
            if (s.$2) {
              await tester.tap(find.byKey(ValueKey('triple-clear-tray-${s.$1}')));
              twin.putBack(s.$1);
            } else {
              await tester.tap(find.byKey(ValueKey('triple-clear-card-${s.$1}')));
              twin.pick(s.$1);
            }
          }
          await tester.pump(const Duration(milliseconds: 50));
        }
        await tester.pump(const Duration(milliseconds: 300));
        expect(twin.isFinished, isTrue);
        expect(find.byKey(const ValueKey('triple-clear-result')), findsOneWidget);
        expect(twin.misses, 0);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
