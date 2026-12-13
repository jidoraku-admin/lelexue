import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/collection_content.dart';
import 'package:lelexue_english/domain/progress.dart';
import 'package:lelexue_english/main.dart';
import 'package:lelexue_english/ui/collection_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/unit_files.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMessageHandler('flutter/assets', (message) async {
          final key = utf8.decode(message!.buffer.asUint8List());
          final file = File(key);
          if (!file.existsSync()) return null;
          return ByteData.sublistView(file.readAsBytesSync());
        });
  });

  test('Boss 一次通过授予徽章，且只授予一次并随进度保存', () {
    final p = Progress();
    expect(p.recordBossRun('boss', 'Unit 1', passed: true), [
      'english.boss_first_try',
    ]);
    expect(p.recordBossRun('boss', 'Unit 1', passed: true), isEmpty);
    final back = Progress.fromJson(p.toJson());
    expect(ownedBadges(back), contains('english.boss_first_try'));
  });

  test('先失败后通过授予补救逆袭，不授予一次通过', () {
    final p = Progress();
    expect(p.recordBossRun('boss', 'Unit 1', passed: false), isEmpty);
    expect(p.recordBossRun('boss', 'Unit 1', passed: true), [
      'english.remedial_comeback',
    ]);
  });

  test('知识点星级取掌握记录中的最高等级，2★ 才发技能卡', () {
    final p = Progress(mastered: ['kp.a#1', 'kp.a#2', 'kp.b#1', 'kp.c#3']);
    expect(knowledgePointStars(p), {'kp.a': 2, 'kp.b': 1, 'kp.c': 3});
    expect(ownedSkillCards(p), {'kp.a', 'kp.c'});
  });

  testWidgets('从 main.dart 进 Unit 1 地图可打开收集页，五个分区可达', (tester) async {
    SharedPreferences.setMockInitialValues({
      'english.firstExperience.done.v1': true,
    });
    await tester.pumpWidget(const LelexueEnglishApp());
    await tester.pumpAndSettle(const Duration(seconds: 1));
    await tester.tap(find.text('Unit 1 Greetings'));
    await tester.pumpAndSettle(const Duration(seconds: 1));

    await tester.tap(find.byTooltip('我的收集'));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('collection-album')),
      findsOneWidget,
    );
    final total = loadUnitFile('unit1.json').knowledgePoints.length;
    expect(find.text('已点亮 0/$total（彩色 0）'), findsOneWidget);

    await tester.tap(find.text('徽章'));
    await tester.pumpAndSettle();
    expect(find.text('一次通过 Boss'), findsOneWidget);

    await tester.tap(find.text('装饰'));
    await tester.pumpAndSettle();
    expect(find.text('门口彩灯'), findsOneWidget);

    await tester.tap(find.text('宝箱'));
    await tester.pumpAndSettle();
    expect(find.text('暂无可开启的宝箱'), findsOneWidget);
    expect(find.text('公开概率'), findsOneWidget);

    await tester.tap(find.text('技能卡'));
    await tester.pumpAndSettle();
    expect(find.text('2★ 后获得'), findsWidgets);
  });

  testWidgets('Boss 通过后可开一次宝箱，开启后不能再开，装饰进入已拥有', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final unit = loadUnitFile('unit1.json');
    final boss = unit.levels.firstWhere((l) => l.isBoss);
    final progress = Progress(stars: {boss.id: 2});

    await tester.pumpWidget(
      MaterialApp(
        home: CollectionPage(unit: unit, progress: progress, random: Random(1)),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('宝箱'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey<String>('chest-open')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey<String>('chest-result')), findsOneWidget);
    expect(find.text('暂无可开启的宝箱'), findsOneWidget);

    await tester.tap(find.text('装饰'));
    await tester.pumpAndSettle();
    // Boss 固定三件 + 宝箱一件。
    expect(find.text('已拥有'), findsNWidgets(4));
  });
}
