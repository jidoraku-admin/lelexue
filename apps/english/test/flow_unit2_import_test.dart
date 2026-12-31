import 'support/spell_test_helper.dart';

import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show ValueKey;
import 'package:flutter/widgets.dart' show Scrollable;
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/progress_store.dart';
import 'package:lelexue_english/domain/progress.dart';
import 'package:lelexue_english/domain/unit.dart';
import 'package:lelexue_english/domain/unit_loader.dart';
import 'package:lelexue_english/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// EN-T-105（WBS 22.2）：验证 0025 第 2 条。
/// Unit 2 只靠 assets/data/pep/unit2.json 数据导入，不改任何代码，
/// 用与 Unit 1 完全相同的应用代码走完地图 → 全部关卡。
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

  testWidgets('第 2 单元仅靠数据导入即可按顺序通关', (tester) async {
    SharedPreferences.setMockInitialValues({
      'english.firstExperience.done.v1': true,
      'english.diagnostic.done.v1': true,
    });
    // 单元解锁规则（#25 中事决定 A）：Unit 1 验收通过后 Unit 2 首关解锁。
    await const ProgressStore(unitCode: 'Unit 1')
        .save(Progress()..markAcceptancePassed());
    final unit = const UnitLoader().parse(
      File('assets/data/pep/unit2.json').readAsStringSync(),
    );
    expect(unit.levels, isNotEmpty);

    await tester.pumpWidget(const LelexueEnglishApp());
    await tester.pumpAndSettle(const Duration(seconds: 1));
    await tester.ensureVisible(find.text('Unit 2 Different families'));
    await tester.pump();
    await tester.tap(find.text('Unit 2 Different families'));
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

    for (final Level level in unit.levels) {
      await tester.scrollUntilVisible(
        find.text(level.title),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(level.title).first);
      await tester.pumpAndSettle();

      for (var i = 0; i < level.questions.length; i++) {
        // Boss 抽题由应用决定，按屏幕上实际显示的题面在本单元全部题目中找到对应题。
        final q = unit.levels
            .expand((l) => l.questions)
            .firstWhere(
              (c) =>
                  find.text(c.prompt).evaluate().isNotEmpty &&
                  c.options.every((o) => find.text(o).evaluate().isNotEmpty),
              orElse: () => level.questions[i],
            );
        final correct = q.options[q.answer];
        if (spellPadShown()) {
          await spellWord(tester, correct);
        } else {
          await tester.ensureVisible(find.text(correct).first);
          await tester.tap(find.text(correct).first);
        }
        await tester.pump(const Duration(milliseconds: 300));
        expect(
          find.byKey(const ValueKey<String>('next')),
          findsOneWidget,
          reason: '${level.id} ${q.id}',
        );
        await tester.ensureVisible(find.byKey(const ValueKey<String>('next')));
        await tester.tap(find.byKey(const ValueKey<String>('next')));
        await tester.pump(const Duration(milliseconds: 300));
      }

      expect(find.text('过关！'), findsOneWidget, reason: level.id);
      await tester.ensureVisible(find.text('返回地图'));
      await tester.tap(find.text('返回地图'));
      await tester.pumpAndSettle();
    }
  });
}
