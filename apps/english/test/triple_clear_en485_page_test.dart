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
const _unit = 'assets/data/pep/unit1.json';

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 25; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 200)),
    );
    await tester.pump(const Duration(milliseconds: 100));
    if (find.byType(Text).evaluate().length > 1) break;
  }
}

TripleClearRound _twin(int lesson, int seed) {
  final data = jsonDecode(
    File('assets/data/pep/match_clear.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final pairs = tripleClearFromJson(data, 'unit1', lesson: lesson, seed: seed)!;
  return TripleClearRound(pairs: pairs, seed: seed, keepOrder: true);
}

void main() {
  SpeechPlayer.enabled = false;
  setUp(() => (rootBundle as CachingAssetBundle).clear());

  testWidgets('读音牌：先写「听 0/2」，点小喇叭听两遍后牌面写出单词', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    // 选一个开局就有读音牌在最上面的牌序。
    var seed = 0;
    while (!_twin(
      1,
      seed,
    ).pickable.any((i) => _twin(1, seed).cards[i].kind == TripleKind.sound)) {
      seed++;
    }
    await tester.pumpWidget(
      MaterialApp(
        home: TripleClearPage(assetPath: _unit, lesson: 1, seed: seed),
      ),
    );
    await _settle(tester);
    final twin = _twin(1, seed);
    final snd = twin.pickable.firstWhere(
      (i) => twin.cards[i].kind == TripleKind.sound,
    );
    expect(find.text('听 0/2'), findsWidgets);
    // 小喇叭在牌的右上角，落在牌里面。
    final card = tester.getRect(find.byKey(ValueKey('triple-clear-card-$snd')));
    final btn = tester.getRect(
      find.byKey(ValueKey('triple-clear-listen-$snd')),
    );
    expect(card.contains(btn.center), isTrue);
    expect(btn.center.dx, greaterThan(card.center.dx));
    expect(btn.center.dy, lessThan(card.center.dy));
    await tester.tap(find.byKey(ValueKey('triple-clear-listen-$snd')));
    await tester.pump();
    expect(find.text('听 1/2'), findsWidgets);
    // EN-T-515：听一遍后露出首字母和字母数。
    final mask = tester.widget<Text>(
      find.byKey(ValueKey('triple-clear-sound-mask-$snd')),
    );
    final w = twin.cards[snd].label;
    expect(mask.data, '${w[0]}${' _' * (w.length - 1)}');
    await tester.tap(find.byKey(ValueKey('triple-clear-listen-$snd')));
    await tester.pump();
    expect(find.text(twin.cards[snd].label), findsWidgets);
    expect(
      find.byKey(ValueKey('triple-clear-sound-label-$snd')),
      findsOneWidget,
    );
    expect(
      tester
          .widget<Text>(find.byKey(ValueKey('triple-clear-sound-label-$snd')))
          .data,
      twin.cards[snd].label,
    );
  });

  testWidgets('照手指提示玩：能玩到结算页，没有走弯路（第 1 课）', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(home: TripleClearPage(assetPath: _unit, lesson: 1)),
    );
    await _settle(tester);
    final twin = _twin(1, 0);
    for (var step = 0; step < 60 && !twin.isFinished; step++) {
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
    expect(find.byKey(const ValueKey('triple-clear-result')), findsOneWidget);
    expect(twin.misses, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('EN-T-533 听不清？看文字：点一下读音牌就写出单词，不算错', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var seed = 0;
    while (!_twin(
      1,
      seed,
    ).pickable.any((i) => _twin(1, seed).cards[i].kind == TripleKind.sound)) {
      seed++;
    }
    await tester.pumpWidget(
      MaterialApp(
        home: TripleClearPage(assetPath: _unit, lesson: 1, seed: seed),
      ),
    );
    await _settle(tester);
    final twin = _twin(1, seed);
    final snd = twin.pickable.firstWhere(
      (i) => twin.cards[i].kind == TripleKind.sound,
    );
    expect(find.text('听 0/2'), findsWidgets);
    // 没听满两遍：按钮不可用，牌面不写字。
    await tester.tap(find.byKey(const ValueKey('triple-clear-show-text')));
    await tester.pump();
    expect(find.text('听 0/2'), findsWidgets);
    expect(find.text('再听 2 遍后可看文字'), findsOneWidget);
    await tester.tap(find.byKey(ValueKey('triple-clear-listen-$snd')));
    await tester.tap(find.byKey(ValueKey('triple-clear-listen-$snd')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('triple-clear-show-text')));
    await tester.pump();
    expect(find.text('听 0/2'), findsNothing);
    expect(
      tester
          .widget<Text>(find.byKey(ValueKey('triple-clear-sound-label-$snd')))
          .data,
      twin.cards[snd].label,
    );
    expect(find.text('收起读音牌文字'), findsOneWidget);
  });
}
