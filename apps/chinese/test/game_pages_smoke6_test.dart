// CH-90 第六批：配对、阅读选择、偏旁选字、句中选词填空 在 390、1280 宽下玩到结算页。
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/domain/radical_pick_adapter.dart';
import 'package:lelexue_chinese/domain/reading_session.dart';
import 'package:lelexue_chinese/domain/sentence_fill_adapter.dart';
import 'package:lelexue_chinese/domain/unit_data.dart';
import 'package:lelexue_chinese/ui/match_page.dart';
import 'package:lelexue_chinese/ui/radical_pick_page.dart';
import 'package:lelexue_chinese/ui/reading_page.dart';
import 'package:lelexue_chinese/ui/sentence_fill_page.dart';
import 'package:material_ui/material_ui.dart';

import 'volume_paths.dart';

Map<String, dynamic> _json() =>
    jsonDecode(File('$testVolumeDir/chinese-unit1.json').readAsStringSync())
        as Map<String, dynamic>;

ChineseUnitData _unit() => ChineseUnitData.fromJson(_json());

const _sizes = <String, Size>{'390': Size(390, 844), '1280': Size(1280, 800)};

void _setSize(WidgetTester tester, Size s) {
  tester.view.physicalSize = s;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void _expectResult(WidgetTester tester) {
  expect(tester.takeException(), isNull);
  final done = find.byWidgetPredicate(
    (w) =>
        w.key == const ValueKey('session-result') ||
        w.key == const ValueKey('session-summary'),
  );
  expect(done, findsOneWidget, reason: '没有显示结算');
}

Future<void> _tapKey(WidgetTester tester, Key key) async {
  final f = find.byKey(key);
  await tester.ensureVisible(f);
  await tester.tap(f);
  await tester.pump();
  final next = find.byKey(const Key('feedback-continue'));
  if (next.evaluate().isNotEmpty) {
    await tester.tap(next);
    await tester.pump();
  }
}

void main() {
  for (final e in _sizes.entries) {
    testWidgets('配对 @${e.key} 玩到结算页', (tester) async {
      _setSize(tester, e.value);
      final data = _unit();
      await tester.pumpWidget(
        MaterialApp(home: MatchPage(config: buildMatchConfig(data, (_) {}))),
      );
      for (final p in data.matchPairs) {
        await _tapKey(tester, ValueKey('left-${p.id}'));
        await _tapKey(tester, ValueKey('right-${p.id}'));
      }
      _expectResult(tester);
    });

    testWidgets('阅读选择 @${e.key} 玩到结算页', (tester) async {
      _setSize(tester, e.value);
      final data = ReadingData.fromJson(
        _json()['stepD_reading'] as Map<String, dynamic>,
      );
      await tester.pumpWidget(
        MaterialApp(
          home: ReadingPage(data: data, onAnswer: (_) {}),
        ),
      );
      for (final q in data.questions) {
        await _tapKey(tester, ValueKey('reading-option-${q.answerIndex}'));
      }
      _expectResult(tester);
    });

    testWidgets('偏旁选字 @${e.key} 玩到结算页', (tester) async {
      _setSize(tester, e.value);
      final config = buildRadicalPickConfig(_unit(), (_) {}, random: Random(3));
      await tester.pumpWidget(
        MaterialApp(home: RadicalPickPage(config: config)),
      );
      for (final q in config.questions) {
        await _tapKey(tester, ValueKey('option-${q.answer.id}'));
      }
      _expectResult(tester);
    });

    testWidgets('句中选词填空 @${e.key} 玩到结算页', (tester) async {
      _setSize(tester, e.value);
      final config = buildSentenceFillConfig(_unit(), (_) {});
      await tester.pumpWidget(
        MaterialApp(home: SentenceFillPage(config: config)),
      );
      for (final q in config.questions) {
        await _tapKey(tester, ValueKey('sf-option-${q.answer.id}'));
      }
      _expectResult(tester);
    });
  }
}
