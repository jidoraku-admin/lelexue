import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/data/unit_repository.dart';
import 'package:lelexue_english/domain/english_game_adapter.dart'
    show shortMeaning;
import 'package:lelexue_english/domain/unit.dart';
import 'package:lelexue_english/ui/frog_pond_game_page.dart';

/// 真实异步加载资源，用真实时间推进，再交替泵帧。
Future<void> settle(WidgetTester tester, {int rounds = 20}) async {
  for (var i = 0; i < rounds; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// 等待某个控件出现（资源读取是真实异步的）。
Future<void> settleUntil(WidgetTester tester, Finder finder) async {
  for (var i = 0; i < 200 && finder.evaluate().isEmpty; i++) {
    await settle(tester, rounds: 1);
  }
}

const _assetPath = 'assets/data/pep/unit1.json';

/// 读出页面顶部"找：xxx"里的中文，再从单元词表里找到对应的英文。
String currentTargetEn(Unit unit) => currentTargetCandidates(unit).first;

/// 同一中文释义可能对应多个英文词（如 bye / goodbye），返回荷叶上全部候选。
List<String> currentTargetCandidates(Unit unit) {
  final header = find.textContaining('找：').evaluate().first.widget as Text;
  final zh = header.data!.replaceFirst('找：', '');
  final onPad = padWords(unit);
  return [
    for (final w in unit.words)
      if (shortMeaning(w.zh) == zh && onPad.contains(w.en)) w.en,
  ];
}

/// 荷叶上当前显示的全部英文单词。
List<String> padWords(Unit unit) => [
  for (final w in unit.words)
    if (find.text(w.en).evaluate().isNotEmpty) w.en,
];

/// 读出页面顶部的剩余命数。
int lives() {
  final header = find.textContaining('进度 ').evaluate().first.widget as Text;
  return int.parse(RegExp(r'生命 (\d)/3').firstMatch(header.data!)!.group(1)!);
}

Future<void> tapWord(WidgetTester tester, String en) async {
  await tester.ensureVisible(find.text(en));
  await tester.tap(find.text(en));
  await settle(tester, rounds: 2);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  SpeechPlayer.enabled = false;

  setUpAll(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMessageHandler('flutter/assets', (message) async {
          final key = utf8.decode(message!.buffer.asUint8List());
          final file = File(key);
          if (!file.existsSync()) return null;
          return ByteData.sublistView(file.readAsBytesSync());
        });
  });

  // 场景合并在一个用例里：资源异步加载，分开写会互相干扰（与其他用例的做法一致）。
  testWidgets('青蛙吃虫（荷塘版）：静止不动、点错扣命、点对得分、10 个通关', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: FrogPondGamePage(assetPath: _assetPath, seed: 1)),
    );
    await settleUntil(tester, find.text('开始'));
    expect(find.textContaining('虫子不会动'), findsOneWidget);
    await tester.tap(find.text('开始'));
    await settle(tester, rounds: 2);

    final unit = await tester.runAsync(
      () => const UnitRepository().load(_assetPath),
    );

    // 1. 一池荷叶：目标在其中，共 6 只；等待期间位置不变，不会扣命。
    final target = currentTargetEn(unit!);
    final words = padWords(unit);
    expect(words, contains(target));
    expect(words.length, lessThanOrEqualTo(6));
    expect(words.length, greaterThan(1));
    // 一局目标数 = min(10, 词数-1)，不写死词数。
    final goal = unit.words.length - 1 < 10 ? unit.words.length - 1 : 10;
    final before = {for (final w in words) w: tester.getTopLeft(find.text(w))};
    await tester.pump(const Duration(seconds: 20));
    for (final w in words) {
      expect(tester.getTopLeft(find.text(w)), before[w]);
    }
    expect(lives(), 3);
    expect(currentTargetEn(unit), target);

    // 2. 点错：扣一条命，给出提示，目标不变。
    final wrong = words.firstWhere((w) => w != target);
    await tapWord(tester, wrong);
    expect(find.textContaining('不是这个哦'), findsOneWidget);
    expect(lives(), 2);
    expect(currentTargetEn(unit), target);

    // 3. 点对：得分、进度前进（释义重复时 target 取到的未必是本局目标，故逐个候选试）。
    for (final c in currentTargetCandidates(unit)) {
      await tapWord(tester, c);
      if (find.textContaining('进度 1/').evaluate().isNotEmpty) break;
    }
    expect(find.textContaining('分数 10'), findsOneWidget);
    expect(find.textContaining('进度 1/$goal'), findsOneWidget);

    // 4. 一直点对，直到通关：应出现结束卡片，题量不写死。
    for (
      var k = 0;
      k < 14 && find.textContaining('一组').evaluate().isEmpty;
      k++
    ) {
      // 释义重复时，候选逐个试，直到进度前进。
      final before = find.textContaining('进度 ').evaluate().first.widget as Text;
      for (final c in currentTargetCandidates(unit)) {
        await tapWord(tester, c);
        final now = find.textContaining('进度 ').evaluate().firstOrNull;
        if (now == null || (now.widget as Text).data != before.data) break;
      }
    }
    expect(find.textContaining('一组'), findsOneWidget, reason: '通关后应出现结束卡片');
    expect(find.text('这一局学到了什么'), findsOneWidget);
  });
}
