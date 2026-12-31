import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/collection_content.dart';
import 'package:lelexue_english/domain/progress.dart';
import 'package:lelexue_english/main.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/unit_files.dart';

/// EN-T-214：14.4 装饰接入首页（单元地图）。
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

  test('已拥有装饰 = Boss 固定奖励 + 宝箱装饰，按配置顺序', () {
    final unit = loadUnitFile('pep/unit1.json');
    final boss = unit.levels.firstWhere((l) => l.isBoss);
    expect(
      ownedDecorationIds(
        unit: unit,
        progress: Progress(),
        chestDecorations: {},
      ),
      isEmpty,
    );
    expect(
      ownedDecorationIds(
        unit: unit,
        progress: Progress(stars: {boss.id: 2}),
        chestDecorations: {'deco.chest.windmill'},
      ),
      [
        'deco.u1.lantern',
        'deco.u1.flowerbed',
        'deco.u1.cabin',
        'deco.chest.windmill',
      ],
    );
  });

  testWidgets('从 main.dart 进 Unit 1 地图：没有装饰时不显示装饰区', (tester) async {
    SharedPreferences.setMockInitialValues({
      'english.firstExperience.done.v1': true,
    });
    await tester.pumpWidget(const LelexueEnglishApp());
    await tester.pumpAndSettle(const Duration(seconds: 1));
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
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(
      find.byKey(const ValueKey<String>('home-decorations')),
      findsNothing,
    );
  });
}
