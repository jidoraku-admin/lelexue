import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/question_type_bank.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/main.dart';
import 'package:lelexue_english/ui/dialogue_page.dart';
import 'package:lelexue_english/ui/listen_choose_page.dart';
import 'package:lelexue_english/ui/passage_page.dart';
import 'package:lelexue_english/ui/transform_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

// 25.3 题型页面接入：从 main.dart 进入单元地图，经「题型挑战」打开四类题型页面。
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  SpeechPlayer.enabled = false;

  setUpAll(() {
    for (final ch in [
      'xyz.luan/audioplayers.global',
      'xyz.luan/audioplayers.global/events',
      'xyz.luan/audioplayers',
    ]) {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMessageHandler(ch, (message) async => null);
    }
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMessageHandler('flutter/assets', (message) async {
          final key = utf8.decode(message!.buffer.asUint8List());
          final file = File(key);
          if (!file.existsSync()) return null;
          return ByteData.sublistView(file.readAsBytesSync());
        });
  });

  setUp(() {
    rootBundle.clear();
    SharedPreferences.setMockInitialValues({
      'english.firstExperience.done.v1': true,
    });
  });

  Future<void> waitFor(WidgetTester tester, Finder f) async {
    for (var i = 0; i < 60 && f.evaluate().isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  test('题型清单与 question_router 的四类题型一致', () {
    expect(questionTypeEntries.map((e) => e.itemType), [
      'listen_choose',
      'transform',
      'complete_dialogue',
      'judge_passage',
    ]);
  });

  testWidgets('Unit 1 地图 → 题型挑战 → 四类题型页面都能打开', (tester) async {
    await tester.pumpWidget(const LelexueEnglishApp());
    await waitFor(tester, find.text('Unit 1 Making friends'));
    await tester.ensureVisible(find.text('Unit 1 Making friends'));
    await tester.pump();
    await tester.tap(find.text('Unit 1 Making friends'));
    await tester.pumpAndSettle(const Duration(seconds: 1));
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey<String>('open-unit-overview')),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(
      find.byKey(const ValueKey<String>('open-unit-overview')),
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey<String>('open-unit-overview')));
    await waitFor(tester, find.text('认词关 1'));
    await tester.pumpAndSettle();

    final entry = find.byKey(const Key('open-question-types'));
    await tester.ensureVisible(entry);
    await tester.pumpAndSettle();
    await tester.tap(entry);
    await waitFor(tester, find.byKey(const Key('qtype-listen_choose')));
    await tester.pumpAndSettle();
    // 视觉 v2（EN-T-286）：共通卡片，无默认 Card/ListTile。
    expect(find.byType(LxCard), findsWidgets);
    expect(find.byType(ListTile), findsNothing);

    const pages = <String, Type>{
      'listen_choose': ListenChoosePage,
      'transform': TransformPage,
      'complete_dialogue': DialoguePage,
      'judge_passage': PassagePage,
    };
    for (final e in pages.entries) {
      final tile = find.byKey(Key('qtype-${e.key}'));
      expect(tile, findsOneWidget, reason: e.key);
      await tester.tap(tile);
      await tester.pumpAndSettle();
      expect(find.byType(e.value), findsOneWidget, reason: e.key);
      await tester.pageBack();
      await tester.pumpAndSettle();
    }
  });
}
