import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart' show CachingAssetBundle, rootBundle;
import 'package:lelexue_english/ui/en_sentence_build_view.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/domain/exam_hall_adapter.dart';
import 'package:lelexue_english/domain/exam_hall_round.dart';
import 'package:lelexue_english/domain/unit_loader.dart';
import 'package:lelexue_english/ui/exam_hall_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart' show Mascot;

/// EN-T-325：考场切磋冒烟——390、1280 宽能打开、不空白，
/// 按同一 seed 在旁边建一局「标准答案」，逐式逐题摆对，玩到结算页并显示古籍与结果。
/// 每个文件只放一个用例：同文件内多个用例共用 rootBundle 缓存，资源会偶发读不到。
const _base = 'assets/data/pep';
const _unit = '$_base/unit1.json';

ExamHallRound _mirror() {
  final src = File(_unit).readAsStringSync();
  return examHallFromData(
    examJson: jsonDecode(
      File('$_base/exam_hall.json').readAsStringSync(),
    ) as Map<String, dynamic>,
    unitKey: 'unit1',
    unit: const UnitLoader().parse(src),
    unitJson: jsonDecode(src) as Map<String, dynamic>,
    listenPlaceJson: jsonDecode(
      File('$_base/listen_place.json').readAsStringSync(),
    ) as Map<String, dynamic>,
    seed: 7,
  )!;
}

/// 在标准答案那局里答对当前题，并返回要放到页面引擎里的 (槽位, 块) 对。
List<(String, String)> _answer(ExamStage s) {
  final pairs = <(String, String)>[];
  if (s is WordDragStage) {
    for (var i = 0; i < s.round.current.parts.length; i++) {
      pairs.add(('s$i', 'p$i'));
    }
  } else if (s is SentenceBlocksStage) {
    for (var i = 0; i < s.round.current.chunks.length; i++) {
      pairs.add(('s$i', 'p$i'));
    }
  } else if (s is ListenPlaceStage) {
    pairs.add((s.round.current.slot, s.round.current.item));
    final also = s.round.current.also;
    if (also != null) pairs.add((also.slot, also.item));
  }
  for (final p in pairs) {
    s.engine.place(p.$1, p.$2);
  }
  s.noteResult(s.engine.submit().completed);
  return pairs;
}

void main() {
  SpeechPlayer.enabled = false;
  testWidgets('考场切磋：390、1280 宽能玩到结算页', (tester) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.devicePixelRatio = 1;
    for (final width in [390.0, 1280.0]) {
      (rootBundle as CachingAssetBundle).clear();
      tester.view.physicalSize = Size(width, 900);
      await tester.pumpWidget(
        MaterialApp(
          key: ValueKey(width),
          home: const ExamHallPage(assetPath: _unit, seed: 7),
        ),
      );
      final view = find.byType(EnSentenceBuildView);
      for (var i = 0; i < 40 && view.evaluate().isEmpty; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 200)),
        );
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(view, findsOneWidget, reason: '$width 整屏空白：没有考场');

      final mirror = _mirror();
      final result = find.byKey(const ValueKey('exam-hall-result'));
      final next = find.byKey(const ValueKey('exam-hall-next'));
      var guard = 0;
      while (result.evaluate().isEmpty && guard++ < 80) {
        final st = mirror.stage;
        if (st is ListenPlaceStage) {
          // EN-T-594：双指令题的题面要说「两句、两张牌」，不能还写「只放一张」。
          final hint = tester
              .widget<Text>(find.byKey(const ValueKey('exam-hall-hint')))
              .data!;
          expect(
            hint.contains(st.round.current.also == null ? '只放一张' : '两张'),
            isTrue,
            reason: '$width 听音摆放题面与题型不符：$hint',
          );
        }
        final pairs = _answer(mirror.stage);
        final engine = tester.widget<EnSentenceBuildView>(view).engine;
        for (final p in pairs) {
          engine.place(p.$1, p.$2);
        }
        await tester.pump();
        await tester.tap(find.text('检查'));
        await tester.pump(const Duration(milliseconds: 400));
        expect(tester.takeException(), isNull, reason: '$width');
        expect(next, findsOneWidget, reason: '$width 摆对了没有下一步');
        await tester.tap(next);
        await tester.pump(const Duration(milliseconds: 400));
        if (mirror.isFinished) {
          break;
        } else if (mirror.stage.isFinished) {
          mirror.nextStage();
        } else {
          mirror.stage.next();
        }
      }
      expect(tester.takeException(), isNull, reason: '$width');
      expect(result, findsOneWidget, reason: '$width 没有到结算页');
      expect(find.textContaining('一组'), findsOneWidget, reason: '$width');
      expect(find.byType(Mascot), findsOneWidget, reason: '$width 没有乐乐');
      expect(find.byIcon(Icons.star_rounded), findsWidgets, reason: '$width');
      expect(find.text('这一局学到了什么'), findsOneWidget, reason: '$width');
    }
  });
}
