import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/ch02_boss_page.dart';
import 'package:lelexue_physics/ch03_boss_page.dart';
import 'package:lelexue_physics/ch04_boss_page.dart';
import 'package:lelexue_physics/ch05_boss_page.dart';
import 'package:lelexue_physics/ch06_boss_page.dart';
import 'package:lelexue_physics/data/ch02_boss_questions.dart';
import 'package:lelexue_physics/data/ch03_boss_questions.dart';
import 'package:lelexue_physics/data/ch04_boss_questions.dart';
import 'package:lelexue_physics/data/ch05_boss_questions.dart';
import 'package:lelexue_physics/data/ch06_boss_questions.dart';
import 'package:lelexue_physics/data/question_bank.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import '../support/knowledge_fixture.dart';
import '../support/settlement_expect.dart';

// PH-IN-41：第二至六章 Boss 页 390/1280 冒烟（第一章 Boss 见 ch01_boss_test）。
// 打开后有题面和选项；全部答对后显示「击败 Boss」。
void main() {
  const dir = 'assets/pep/g8a/data';
  String data(String name) => File('$dir/$name.json').readAsStringSync();
  QuestionBank bank(String n) => const QuestionBankLoader().parse(data(n));
  const sizes = {'390': Size(390, 3000), '1280': Size(1280, 3000)};

  Future<void> playAll(WidgetTester t, Widget page, List<int> correct) async {
    await t.pumpWidget(MaterialApp(home: page));
    expect(
      find.byKey(const Key('boss-option-0')),
      findsOneWidget,
      reason: 'Boss 页打开后没有选项',
    );
    for (final c in correct) {
      final opt = find.byKey(Key('boss-option-$c'));
      await t.ensureVisible(opt);
      await t.tap(opt);
      await t.pump();
      // 只有第三章给「下一题」设了 key；其余章按钮是页面里最后一个 LxButton。
      final keyed = find.byKey(const Key('boss-next'));
      final next = keyed.evaluate().isNotEmpty
          ? keyed
          : find.byType(LxButton).last;
      await t.ensureVisible(next);
      await t.tap(next);
      await t.pump();
    }
    expect(t.takeException(), isNull);
    expect(find.textContaining('击败 Boss'), findsOneWidget);
    // PH-IN-83：走到结算页能看到乐乐、星级、下一步。
    expectSettlementShown();
  }

  for (final s in sizes.entries) {
    Future<void> setSize(WidgetTester t) async {
      await t.binding.setSurfaceSize(s.value);
      addTearDown(() => t.binding.setSurfaceSize(null));
    }

    testWidgets('第二章 Boss @${s.key}：答对后击败', (t) async {
      await setSize(t);
      final d = Ch02BossQuestions.fromBank(bank('ch02-boss'), knowledgeTable);
      await playAll(
        t,
        Ch02BossPage(questions: d.formal, reserve: d.reserve, texts: d.texts),
        [for (final q in d.formal) q.correctIndex],
      );
    });

    testWidgets('第三章 Boss @${s.key}：答对后击败', (t) async {
      await setSize(t);
      final d = Ch03BossQuestions.fromBank(bank('ch03-boss'), knowledgeTable);
      await playAll(
        t,
        Ch03BossPage(questions: d.formal, reserve: d.reserve, texts: d.texts),
        [for (final q in d.formal) q.correctIndex],
      );
    });

    testWidgets('第四章 Boss @${s.key}：答对后击败', (t) async {
      await setSize(t);
      final d = Ch04BossQuestions.fromBank(bank('ch04-boss'), knowledgeTable);
      await playAll(
        t,
        Ch04BossPage(
          questions: d.formal,
          reserve: d.reserve,
          texts: Ch04BossTexts.parse(data('ch04-boss-page')),
        ),
        [for (final q in d.formal) q.correctIndex],
      );
    });

    testWidgets('第五章 Boss @${s.key}：答对后击败', (t) async {
      await setSize(t);
      final d = Ch05BossQuestions.fromBank(bank('ch05-boss'), knowledgeTable);
      await playAll(
        t,
        Ch05BossPage(questions: d.formal, reserve: d.reserve, texts: d.texts),
        [for (final q in d.formal) q.correctIndex],
      );
    });

    testWidgets('第六章 Boss @${s.key}：答对后击败', (t) async {
      await setSize(t);
      final d = Ch06BossQuestions.fromBank(bank('ch06-boss'), knowledgeTable);
      await playAll(
        t,
        Ch06BossPage(
          questions: d.formal,
          reserve: d.reserve,
          texts: Ch06BossTexts.parse(data('ch06-boss-page')),
        ),
        [for (final q in d.formal) q.correctIndex],
      );
    });
  }
}
