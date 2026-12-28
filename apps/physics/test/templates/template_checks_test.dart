import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/data/option_shuffle.dart';
import 'package:lelexue_physics/templates/template_checks.dart';
import 'package:material_ui/material_ui.dart';

// PH-IN-39：R10 过关考验。
void main() {
  final mappingSrc = File('assets/pep/g8a/data/check_mapping.json')
      .readAsStringSync();
  final mapping = parseCheckMapping(jsonDecode(mappingSrc));

  List<Map<String, dynamic>> loadBank(String f) => [
    for (final q
        in (jsonDecode(File('assets/pep/g8a/data/$f').readAsStringSync())
                as Map)['questions']
            as List)
      Map<String, dynamic>.from(q as Map),
  ];

  group('数据', () {
    test('覆盖 14 个题库且知识点在题库里存在（含 PH-IN-173 两个场景题库）', () {
      expect(mapping.games.length, 14);
      expect(mapping.hiddenBankIds.length, 14);
      for (final g in mapping.games) {
        final bank = loadBank(g.bankFile);
        final lessons = {for (final q in bank) q['lesson']};
        for (final k in g.spec.knowledgeIds) {
          expect(lessons, contains(k), reason: '${g.bankFile} 缺 $k');
        }
        expect(g.spec.count, inInclusiveRange(2, 3));
        expect(bank.length, greaterThanOrEqualTo(g.spec.count));
      }
    });

    test('缺文案键或缺 games 抛 FormatException', () {
      final m = jsonDecode(mappingSrc) as Map<String, dynamic>;
      for (final k in checkTextKeys) {
        final copy = jsonDecode(mappingSrc) as Map<String, dynamic>;
        (copy['texts'] as Map).remove(k);
        expect(() => parseCheckMapping(copy), throwsFormatException);
      }
      m.remove('games');
      expect(() => parseCheckMapping(m), throwsFormatException);
    });
  });

  group('pickChecks', () {
    final bank = loadBank('ch01_application.json');
    const spec = CheckSpec(
      bankId: 'ch01_application',
      count: 3,
      knowledgeIds: ['ch01-l2', 'ch01-l3', 'ch01-l4'],
    );

    test('抽题数正确，按知识点各一题', () {
      final p = pickChecks(bank, spec);
      expect(p.length, 3);
      expect({for (final q in p) q['lesson']}.length, 3);
    });

    test('种子可复现', () {
      expect(pickChecks(bank, spec, seed: 7), pickChecks(bank, spec, seed: 7));
    });

    test('题库不足时不超过题库', () {
      final small = bank.take(1).toList();
      expect(
        pickChecks(
          small,
          const CheckSpec(bankId: 'x', count: 3, knowledgeIds: []),
        ).length,
        1,
      );
    });

    test('同一题型连续不超过 3', () {
      final qs = [
        for (var i = 0; i < 6; i++)
          {'prompt': 'a$i', 'type': 'A', 'lesson': 'k'},
        {'prompt': 'b', 'type': 'B', 'lesson': 'k'},
      ];
      final p = pickChecks(
        qs,
        const CheckSpec(bankId: 'x', count: 5, knowledgeIds: []),
      );
      var run = 1;
      for (var i = 1; i < p.length; i++) {
        run = p[i]['type'] == p[i - 1]['type'] ? run + 1 : 1;
        expect(run, lessThanOrEqualTo(3));
      }
    });
  });

  group('页面流程', () {
    final bankFile = 'ch06-balance-reading.json';
    final src = File('assets/pep/g8a/data/$bankFile').readAsStringSync();
    final entry = mapping.games.firstWhere((g) => g.bankFile == bankFile);

    Widget host(VoidCallback onPassed) => MaterialApp(
      home: Scaffold(
        body: TemplateChecks(
          spec: entry.spec,
          onPassed: onPassed,
          source: src,
          mappingSource: mappingSrc,
          bankFile: bankFile,
        ),
      ),
    );

    void tall(WidgetTester t) {
      t.view.physicalSize = const Size(800, 3000);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
    }

    Future<void> tapKey(WidgetTester t, String k) async {
      await t.ensureVisible(find.byKey(Key(k)));
      await t.tap(find.byKey(Key(k)));
      await t.pump();
    }

    /// 正确选项下标：用与页面相同的抽题结果。
    int answerOf(String prompt) {
      final q = loadBank(bankFile).firstWhere((q) => q['prompt'] == prompt);
      final sh = shuffleOptions('${q['id'] ?? q['prompt']}', [
        for (final o in q['options'] as List) o as String,
      ], q['answer'] as int);
      return sh.answer;
    }

    String prompt(WidgetTester t) =>
        (t.widget(find.byKey(const Key('checks-prompt'))) as Text).data!;

    testWidgets('全答对：上报一次', (t) async {
      tall(t);
      var n = 0;
      await t.pumpWidget(host(() => n++));
      await t.pumpAndSettle();
      for (var i = 0; i < entry.spec.count; i++) {
        await tapKey(t, 'checks-option-${answerOf(prompt(t))}');
        await tapKey(t, 'checks-next');
      }
      expect(find.byKey(const Key('checks-passed')), findsOneWidget);
      expect(n, 1);
    });

    testWidgets('答错的题回放一次，再答后通过，仍只上报一次', (t) async {
      tall(t);
      var n = 0;
      await t.pumpWidget(host(() => n++));
      await t.pumpAndSettle();
      final first = prompt(t);
      final wrongIdx = (answerOf(first) + 1) % 2;
      await tapKey(t, 'checks-option-$wrongIdx');
      expect(find.byKey(const Key('checks-fb')), findsOneWidget);
      await tapKey(t, 'checks-next');
      for (var i = 1; i < entry.spec.count; i++) {
        await tapKey(t, 'checks-option-${answerOf(prompt(t))}');
        await tapKey(t, 'checks-next');
      }
      expect(n, 0);
      expect(prompt(t), first);
      await tapKey(t, 'checks-option-${answerOf(first)}');
      await tapKey(t, 'checks-next');
      expect(find.byKey(const Key('checks-passed')), findsOneWidget);
      expect(n, 1);
    });
  });
}
