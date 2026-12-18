import 'package:lelexue_english/data/unit_index.dart';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show ListView, Scrollable, ValueKey;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show ButtonStyleButton;
import 'package:lelexue_english/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/unit_files.dart';

void main() {
  // 旧流程测试沿用精通版数据，EN-T-273 清理时一并迁移。
  UnitIndex.defaultIndexPath = UnitIndex.legacyIndexPath;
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

  testWidgets('单元未达 2★ 时，地图末尾的单元验收入口不可点击并显示还差几个知识点', (tester) async {
    SharedPreferences.setMockInitialValues({
      'english.firstExperience.done.v1': true,
    });
    await tester.pumpWidget(const LelexueEnglishApp());
    await tester.pumpAndSettle(const Duration(seconds: 1));
    await tester.tap(find.text('Unit 1 Greetings'));
    await tester.pumpAndSettle(const Duration(seconds: 1));
    await tester.tap(find.byKey(const ValueKey<String>('open-unit-overview')));
    await tester.pumpAndSettle(const Duration(seconds: 1));

    final entry = find.byKey(const ValueKey<String>('acceptance-entry'));
    await tester.scrollUntilVisible(
      entry,
      300,
      scrollable: find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first,
    );

    expect(
      find.text(
        '单元验收（还差 ${loadUnitFile('unit1.json').knowledgePoints.length} 个知识点达到 2★）',
      ),
      findsOneWidget,
    );
    final button = tester.widget<ButtonStyleButton>(entry);
    expect(button.onPressed, isNull);
  });
}
