import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart' show CachingAssetBundle, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/ui/textbook_activity_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/settlement_panel.dart';

/// EN-T-511：三个课本活动在 390、1280 宽都能打开、玩到结算；答错不扣分可再选；中途退出回上一页。
Map<String, dynamic> _data() => jsonDecode(
  File('assets/data/pep/textbook_activities.json').readAsStringSync(),
) as Map<String, dynamic>;

Map<String, String> _answers(String unit, String act) => {
  for (final q
      in (((_data()['units'] as Map)[unit] as Map)[act] as Map)['questions']
          as List)
    'activity-q-${(q as Map)['id']}': q['answer'] as String,
};

Future<void> _open(
  WidgetTester tester,
  String unit,
  String act,
  double width,
) async {
  tester.view.physicalSize = Size(width, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: TextbookActivityPage(
        assetPath: 'assets/data/pep/$unit.json',
        activity: act,
      ),
    ),
  );
  for (var i = 0; i < 25; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 200)),
    );
    await tester.pump(const Duration(milliseconds: 100));
    if (find
        .byKey(const ValueKey('activity-instruction'))
        .evaluate()
        .isNotEmpty) {
      break;
    }
  }
}

String? _currentKey(WidgetTester tester, Iterable<String> keys) {
  for (final k in keys) {
    if (find.byKey(ValueKey(k)).evaluate().isNotEmpty) {
      return k;
    }
  }
  return null;
}

void main() {
  SpeechPlayer.enabled = false;
  setUp(() => (rootBundle as CachingAssetBundle).clear());

  for (final width in [390.0, 1280.0]) {
    for (final (unit, act) in [
      ('unit3', 'listen_do'),
      ('unit6', 'count_parts'),
      ('unit6', 'odd_even'),
    ]) {
      testWidgets('$act ${width.toInt()} 宽：先答错一次再答对，全部答完到结算', (tester) async {
        await _open(tester, unit, act, width);
        expect(tester.takeException(), isNull);
        final answers = _answers(unit, act);
        var n = 0;
        var wrongTried = false;
        while (find.byType(SettlementPanel).evaluate().isEmpty && n < 30) {
          final key = _currentKey(tester, answers.keys);
          expect(key, isNotNull, reason: '第 $n 题找不到题目');
          final right = answers[key]!;
          if (!wrongTried) {
            final opts = find
                .byWidgetPredicate(
                  (w) =>
                      w.key is ValueKey<String> &&
                      (w.key! as ValueKey<String>).value.startsWith(
                        'activity-option-',
                      ) &&
                      (w.key! as ValueKey<String>).value !=
                          'activity-option-$right',
                )
                .first;
            await tester.tap(opts);
            await tester.pump(const Duration(milliseconds: 200));
            expect(
              find.byKey(const ValueKey('activity-notice')),
              findsOneWidget,
            );
            expect(
              find.byKey(const ValueKey('activity-next')),
              findsNothing,
              reason: '答错不进下一题',
            );
            wrongTried = true;
          }
          await tester.tap(find.byKey(ValueKey('activity-option-$right')));
          await tester.pump(const Duration(milliseconds: 200));
          expect(find.byKey(const ValueKey('activity-next')), findsOneWidget);
          await tester.tap(find.byKey(const ValueKey('activity-next')));
          await tester.pump(const Duration(milliseconds: 300));
          n++;
        }
        expect(tester.takeException(), isNull);
        expect(find.byType(SettlementPanel), findsOneWidget, reason: '玩到结算页');
        expect(n, greaterThanOrEqualTo(5));
      });
    }
  }

  testWidgets('中途退出回到上一页', (tester) async {
    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (c) => Scaffold(
            body: TextButton(
              key: const ValueKey('go'),
              onPressed: () => Navigator.of(c).push(
                MaterialPageRoute<void>(
                  builder: (_) => const TextbookActivityPage(
                    assetPath: 'assets/data/pep/unit6.json',
                    activity: 'count_parts',
                  ),
                ),
              ),
              child: const Text('go'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const ValueKey('go')));
    for (var i = 0; i < 25; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)),
      );
      await tester.pump(const Duration(milliseconds: 100));
      if (find
          .byKey(const ValueKey('activity-instruction'))
          .evaluate()
          .isNotEmpty) {
        break;
      }
    }
    expect(find.byKey(const ValueKey('activity-instruction')), findsOneWidget);
    await tester.tap(find.byKey(const Key('lesson-close')));
    await tester.pump(const Duration(seconds: 1));
    expect(find.byKey(const ValueKey('go')), findsOneWidget);
  });

  testWidgets('EN-T-467 听做小活动接共通字幕：听满两遍前不见原文，之后可看字', (tester) async {
    SpeechPlayer.enabled = false;
    await _open(tester, 'unit3', 'listen_do', 390);
    expect(find.byKey(const Key('caption-locked')), findsOneWidget);
    expect(find.byKey(const Key('caption-text')), findsNothing);
    final listen = find.byKey(const ValueKey('activity-listen'));
    await tester.tap(listen);
    await tester.pump();
    await tester.tap(listen);
    await tester.pump();
    expect(find.byKey(const Key('caption-locked')), findsNothing);
    await tester.tap(find.byKey(const Key('caption-toggle')));
    await tester.pump();
    expect(find.byKey(const Key('caption-text')), findsOneWidget);
  });
}
