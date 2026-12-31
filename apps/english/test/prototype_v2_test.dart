import 'package:lelexue_english/data/speech_player.dart';
import 'package:material_ui/material_ui.dart' show Icons, MaterialApp;

import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show ValueKey;
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/ui/story_player_page.dart';
import 'package:lelexue_english/ui/match_game_page.dart';
import 'package:lelexue_english/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 资源读取是真实异步，转圈动画也会持续出帧，所以用真实时间与帧交替推进，不用 pumpAndSettle。
Future<void> settle(WidgetTester tester, {int rounds = 30}) async {
  for (var i = 0; i < rounds; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> openUnit1(WidgetTester tester) async {
  await tester.pumpWidget(const LelexueEnglishApp());
  await settle(tester);
  expect(
    find.text('Unit 1 Making friends'),
    findsOneWidget,
    reason: '单元列表应已加载',
  );
  await tester.ensureVisible(find.text('Unit 1 Making friends'));
  await tester.pump();
  await tester.tap(find.text('Unit 1 Making friends'));
  await tester.pumpAndSettle(const Duration(seconds: 1));
  await tester.scrollUntilVisible(
    find.byKey(const ValueKey<String>('open-unit-overview')),
    300,
  );
  await tester.tap(find.byKey(const ValueKey<String>('open-unit-overview')));
  await settle(tester);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  SpeechPlayer.enabled = false;

  setUpAll(() {
    // 音频插件在测试环境没有实现，这里模拟掉，发音相关的代码照常执行。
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

  // 两个玩法放在同一个用例里顺序验证：同一个应用实例中多次加载资源，分开写会互相干扰。
  testWidgets('单元 1：动画开场 → 返回地图 → 翻卡挑战', (tester) async {
    SharedPreferences.setMockInitialValues({
      'english.firstExperience.done.v1': true,
    });
    await openUnit1(tester);

    // 动画开场（EN-T-515）：播本单元故事分镜，不再是空白页；返回后回到地图。
    await tester.tap(find.text('动画开场'));
    await settle(tester, rounds: 40);
    expect(find.byType(StoryPlayerPage), findsOneWidget);
    expect(find.text('跳过'), findsWidgets);
    await tester.pageBack();
    await settle(tester);
    expect(find.text('动画开场'), findsOneWidget, reason: '回到单元地图');

    // 翻卡挑战：可以翻牌，翻开的牌显示文字，未翻的牌仍是问号。
    await tester.tap(find.text('小游戏'));
    await settle(tester);
    // EN-T-513：翻卡配对真玩评分不合格，游戏大厅已下线；页面本身仍可直接打开。
    expect(find.text('翻卡配对'), findsNothing);
    await tester.pumpWidget(
      const MaterialApp(
        home: MatchGamePage(assetPath: 'assets/data/pep/unit1.json'),
      ),
    );
    await settle(tester);
    expect(find.byIcon(Icons.star_border), findsWidgets);
    final before = find.byIcon(Icons.star_border).evaluate().length;
    await tester.tap(find.byIcon(Icons.star_border).first);
    await settle(tester, rounds: 5);
    expect(find.byIcon(Icons.star_border).evaluate().length, before - 1);
  });
}
