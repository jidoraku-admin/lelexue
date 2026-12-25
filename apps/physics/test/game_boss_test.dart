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
          pageOf: (d) {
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

  testWidgets('GameBoss 配了练一练：游戏做满也要做完练一练才过 Boss', (t) async {
    var passed = 0;
    late TemplateDone done;
    await t.pumpWidget(
      MaterialApp(
        home: GameBoss(
          needed: 1,
          recapAsset: 'boss-recap-ch02.json',
          onPassed: () => passed++,
          pageOf: (d) {
            done = d;
            return const SizedBox();
          },
        ),
      ),
    );
    done(const TemplateResult(templateId: 't', sceneId: 'a', hit: true));
    expect(passed, 0, reason: '练一练还没做');
    expect(find.byKey(const Key('boss-recap-open')), findsOneWidget);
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
}
