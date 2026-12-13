import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show ValueKey;
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/main.dart';
import 'package:lelexue_english/ui/collection_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

  test('starsFromMastered 取每个知识点的最高星级', () {
    expect(starsFromMastered(['a#1', 'a#2', 'b#1', 'c#3', 'bad']), {
      'a': 2,
      'b': 1,
      'c': 3,
    });
  });

  testWidgets('单元地图可进入我的收集，再进入徽章墙', (tester) async {
    SharedPreferences.setMockInitialValues({
      'english.firstExperience.done.v1': true,
    });
    await tester.pumpWidget(const LelexueEnglishApp());
    await tester.pumpAndSettle(const Duration(seconds: 1));
    await tester.tap(find.text('Unit 1 Greetings'));
    await tester.pumpAndSettle(const Duration(seconds: 1));

    await tester.tap(find.byKey(const ValueKey<String>('collection-entry')));
    await tester.pumpAndSettle();
    expect(find.text('我的收集'), findsOneWidget);
    expect(find.textContaining('词卡图鉴 0/'), findsOneWidget);
    expect(find.text('伙伴技能卡 0'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey<String>('badge-wall-entry')));
    await tester.pumpAndSettle();
    expect(find.text('我的徽章'), findsWidgets);
  });
}
