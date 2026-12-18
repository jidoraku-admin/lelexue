import 'package:lelexue_english/data/english_edition.dart';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/main.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// EN-T-214：宝箱得到的装饰出现在首页（单元地图）。
void main() {
  englishEditionDir = ''; // 本测试覆盖旧版（精通版）单元结构，EN-T-273 清理时一并改为 PEP 数据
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

  testWidgets('从 main.dart 进 Unit 1 地图：已拥有的宝箱装饰显示在首页', (tester) async {
    SharedPreferences.setMockInitialValues({
      'english.firstExperience.done.v1': true,
      'english.collection.chestDecorations.v1': ['deco.chest.fountain'],
    });
    await tester.pumpWidget(const LelexueEnglishApp());
    await tester.pumpAndSettle(const Duration(seconds: 1));
    await tester.tap(find.text('Unit 1 Greetings'));
    await tester.pumpAndSettle(const Duration(seconds: 1));
    await tester.tap(find.byKey(const ValueKey<String>('open-unit-overview')));
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(
      find.byKey(const ValueKey<String>('home-decorations')),
      findsOneWidget,
    );
    expect(find.text('小喷泉'), findsOneWidget);
  });
}
