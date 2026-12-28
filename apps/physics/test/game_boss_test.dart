import 'support/lamp_texts_fixture.dart';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/entry.dart' show GameBoss;
import 'package:lelexue_physics/choice_level_page.dart';
import 'package:lelexue_physics/data/choice_level.dart';
import 'package:lelexue_physics/templates/template_common.dart';

void main() {
  testWidgets('GameBoss：命中的场景够数才过 Boss，只回调一次，未命中和重复场景不计', (t) async {
    var passed = 0;
    late TemplateDone done;
    await t.pumpWidget(
      MaterialApp(
        home: GameBoss(
          needed: 3,
          onPassed: () => passed++,
          pageOf: (d, _) {
            done = d;
            return const SizedBox();
          },
        ),
      ),
    );
    TemplateResult r(String id, bool hit) =>
        TemplateResult(templateId: 't', sceneId: id, hit: hit);
    done(r('a', true));
    done(r('a', true)); // 同一场景重复不计
    done(r('b', false)); // 未命中不计
    expect(passed, 0);
    done(r('b', true));
    expect(passed, 0);
    done(r('c', true));
    expect(passed, 1);
    done(r('d', true));
    expect(passed, 1);
  });

  for (final n in [2, 3]) {
    test('第 $n 章练一练题库：8 题、选项不重复、答案下标在范围内', () {
      final level = const ChoiceLevelLoader().parseLevel(
        File('assets/pep/g8a/data/boss-recap-ch0$n.json').readAsStringSync(),
      );
      expect(level.questions.length, 8);
      for (final q in level.questions) {
        expect(q.options.toSet().length, q.options.length, reason: q.prompt);
        expect(q.correctIndex, inInclusiveRange(0, q.options.length - 1));
      }
    });
  }

  for (final n in [2, 3]) {
    test('第 $n 章练一练题库（PH-IN-142）：题干不重复、无叠字错字、不提无图的示意图、答案在选项里', () {
      final raw = File('assets/pep/g8a/data/boss-recap-ch0$n.json').readAsStringSync();
      expect(raw.contains('属于属于'), isFalse);
      final level = const ChoiceLevelLoader().parseLevel(raw);
      final prompts = level.questions.map((q) => q.prompt).toList();
      expect(prompts.toSet().length, prompts.length);
      for (final q in level.questions) {
        expect(q.prompt.contains('示意图'), isFalse, reason: q.prompt);
      }
    });
  }

  testWidgets('GameBoss 配了练一练：游戏做满也要做完练一练才过 Boss', (t) async {
    var passed = 0;
    late TemplateDone done;
    await t.pumpWidget(
      MaterialApp(
        home: GameBoss(
          needed: 1,
          recapAsset: 'boss-recap-ch02.json',
          onPassed: () => passed++,
          pageOf: (d, _) {
            done = d;
            return const SizedBox();
          },
        ),
      ),
    );
    done(const TemplateResult(templateId: 't', sceneId: 'a', hit: true));
    expect(passed, 0, reason: '练一练还没做');
    expect(find.byKey(const Key('boss-recap-open')), findsOneWidget);
    // 横幅写明是哪一项、几题、游戏里已做成几关（PH-IN-170）。
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    await t.pump();
    final banner = (t.widget(find.byKey(const Key('boss-recap-banner'))) as Text).data!;
    expect(banner, contains('练一练'));
    expect(banner, matches(RegExp(r'（\d+ 题）')));
    expect(banner, contains('1/1 关'));
    await t.tap(find.byKey(const Key('boss-recap-open')));
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    final level = const ChoiceLevelLoader().parseLevel(
      File('assets/pep/g8a/data/boss-recap-ch02.json').readAsStringSync(),
    );
    for (final q in level.questions) {
      await t.tap(find.byKey(Key('choice-option-${q.correctIndex}')));
      await t.pump();
      await t.tap(find.text('下一题'));
      await t.pump();
    }
    expect(passed, 1);
  });

  testWidgets('GameBoss：够数后弹出「击败 Boss」战果，有回到课；页头用 Boss 名字', (t) async {
    var passed = 0;
    late TemplateDone done;
    String? seenTitle;
    await t.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (c) => TextButton(
            onPressed: () => Navigator.of(c).push(
              MaterialPageRoute<void>(
                builder: (_) => GameBoss(
                  needed: 2,
                  title: '第九章 Boss：测试挑战',
                  onPassed: () => passed++,
                  pageOf: (d, title) {
                    done = d;
                    seenTitle = title;
                    return const SizedBox();
                  },
                ),
              ),
            ),
            child: const Text('进入'),
          ),
        ),
      ),
    );
    await t.binding.setSurfaceSize(const Size(390, 1400));
    await t.tap(find.text('进入'));
    await t.pumpAndSettle();
    expect(seenTitle, '第九章 Boss：测试挑战');
    done(const TemplateResult(templateId: 't', sceneId: 'a', hit: true));
    done(const TemplateResult(templateId: 't', sceneId: 'b', hit: true, misses: 1));
    expect(passed, 1);
    expect(find.byKey(const Key('boss-defeated')), findsNothing);
    await t.pump(const Duration(milliseconds: 1000));
    await t.pump(const Duration(milliseconds: 500));
    expect(find.byKey(const Key('boss-defeated')), findsOneWidget);
    expect(find.textContaining('击败 Boss'), findsWidgets);
    // 点「回到课」：战果页和 Boss 页都关掉，回到最初页面。
    await t.ensureVisible(find.text('回到课'));
    await t.tap(find.text('回到课'));
    await t.pumpAndSettle();
    expect(find.text('进入'), findsOneWidget);
  });

  testWidgets('练一练答错：给出针对本题的讲解，而不是通用提示', (t) async {
    final level = const ChoiceLevelLoader().parseLevel(
      File('assets/pep/g8a/data/boss-recap-ch02.json').readAsStringSync(),
    );
    final q = level.questions.first;
    expect(q.explain, isNotNull);
    await t.pumpWidget(
      MaterialApp(home: ChoiceLevelPage(lampTexts: testLampTexts, level: level)),
    );
    final wrong = List.generate(q.options.length, (i) => i)
        .firstWhere((i) => i != q.correctIndex);
    await t.tap(find.byKey(Key('choice-option-$wrong')));
    await t.pump();
    expect(find.textContaining('这道题的关键：${q.explain}'), findsOneWidget);
    expect(find.text(level.wrongFeedback), findsNothing);
  });

  test('练一练灯灯用本关自己的待机提示和答错追问，不套第一章的话', () {
    for (final n in [2, 3]) {
      final level = const ChoiceLevelParserForTest().load(n);
      final lamp = testLampTexts.withOverrides({
        'idleHint': level.text('hint'),
        'askWrong': level.texts['lampAsk']!,
      });
      expect(lamp['idleHint'], isNot(contains('以谁为标准')));
      expect(lamp['askWrong'], isNot(contains('哪里不一样')));
      expect(lamp['correct'], testLampTexts['correct']);
    }
  });
}

class ChoiceLevelParserForTest {
  const ChoiceLevelParserForTest();
  ChoiceLevel load(int n) => const ChoiceLevelLoader().parseLevel(
        File('assets/pep/g8a/data/boss-recap-ch0$n.json').readAsStringSync(),
      );
}
