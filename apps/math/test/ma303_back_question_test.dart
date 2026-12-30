// MA-303：从练习/应用挑战/闯答错「回到学习」后，学页有「回到刚才那题」；点后回到原题，
// 题号、已答反馈和得分原样保留；回到学习期间步骤条的「练」不显示未解锁。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/learn/learn_data.dart';
import 'package:lelexue_math/learn/learn_page.dart';
import 'package:lelexue_math/unit01/items_loader.dart';
import 'package:lelexue_math/unit01/unit01_loader.dart';
import 'package:lelexue_math/units/lesson_progress.dart';
import 'package:lelexue_math/units/unit_manifest.dart';
import 'package:material_ui/material_ui.dart';

const _g = 'assets/pep/g3a';

Future<String> _read(String f) => Future.value(File(f).readAsStringSync());

Set<String> _kps(int unit, int lesson) {
  final cat = File('$_g/catalog.json').readAsStringSync();
  final m = RegExp(
    '"no": $unit,[\\s\\S]*?"lessons": \\[([\\s\\S]*?)\\n      \\]',
  ).firstMatch(cat)!;
  final l = RegExp(r'"no": (\d+),[\s\S]*?"kps": \[([^\]]*)\]')
      .allMatches(m.group(1)!)
      .firstWhere((e) => e.group(1) == '$lesson');
  return {
    for (final k in RegExp(r'k\d+').allMatches(l.group(2)!))
      'math.g3.v1.u${unit.toString().padLeft(2, '0')}.${k.group(0)}',
  };
}

LearnLesson _learn(int unit, int lesson) {
  final u = unit.toString().padLeft(2, '0');
  final raw = File('$_g/learn/unit$u.json').readAsStringSync();
  return parseLearnUnit(raw)['math.g3.v1.u$u.l${lesson.toString().padLeft(2, '0')}']!;
}

Future<void> _run(
  WidgetTester t, {
  required int unit,
  required int lesson,
  required bool apply,
  required int phase,
  required Size size,
}) async {
  final sem = t.ensureSemantics();
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final spec = unitSpecFor(unit)!;
  final kps = _kps(unit, lesson);
  final file = apply ? spec.applyDataFile! : spec.dataFile!;
  final all = parseUnit01Items(
    filterItemsByKnowledgePoints(await _read(file), kps),
    allowedGames: spec.allowedGames,
  );
  final learn = _learn(unit, lesson);
  final i = all.indexWhere((e) => !e.isFill);
  final first = all[i];
  await t.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (ctx) => Scaffold(
          body: Unit01Loader(
            unitNo: unit,
            applyOnly: apply,
            loadSource: apply
                ? null
                : () async => filterItemsByKnowledgePoints(await _read(file), kps),
            loadAsset: (f) async =>
                filterItemsByKnowledgePoints(await _read(f), kps),
            learnLesson: learn,
            // 与 MathEntry._openLearnAt 的接法一致。
            onBackToLearn: (screen) => Navigator.of(ctx).push(
              MaterialPageRoute(
                builder: (c) => LearnPage(
                  title: '学：test',
                  lesson: learn,
                  jumpTo: screen,
                  phase: phase,
                  onBackToQuestion: () => Navigator.of(c).maybePop(),
                  onLearned: () {},
                ),
              ),
            ),
            initialIndex: i,
          ),
        ),
      ),
    ),
  );
  await t.pumpAndSettle();
  final progress0 = (t.widget(find.byKey(const Key('item-progress'))) as Text).data;
  final prompt0 = (t.widget(find.byKey(const Key('prompt'))) as Text).data;
  final wrong = first.distractors.firstWhere((d) => d != first.answer);
  await t.ensureVisible(find.byKey(Key('option-$wrong')));
  await t.tap(find.byKey(Key('option-$wrong')));
  await t.pumpAndSettle();
  await t.ensureVisible(find.byKey(const Key('learn-back')));
  await t.tap(find.byKey(const Key('learn-back')));
  await t.pumpAndSettle();
  // 学页：有「回到刚才那题」，在屏内；「练」「闯」按来源环节显示，不是未解锁。
  final back = find.byKey(const Key('learn-back-to-question'));
  expect(back, findsOneWidget);
  final r = t.getRect(back);
  expect(r.bottom, lessThanOrEqualTo(size.height));
  expect(r.top, greaterThanOrEqualTo(0));
  final label = t.getSemantics(find.byKey(Key('lesson-phase-$phase'))).label;
  expect(label.contains('未解锁'), isFalse, reason: label);
  await t.tap(back);
  await t.pumpAndSettle();
  // 回到原题：题号、题干不变，答错反馈还在，没有多记一次作答。
  expect(find.byKey(const Key('learn-screen')), findsNothing);
  expect((t.widget(find.byKey(const Key('item-progress'))) as Text).data, progress0);
  expect((t.widget(find.byKey(const Key('prompt'))) as Text).data, prompt0);
  expect(find.text('我知道了'), findsOneWidget);
  sem.dispose();
}

void main() {
  for (final size in const [Size(1905, 840), Size(360, 640)]) {
    final tag = '${size.width.toInt()}×${size.height.toInt()}';
    testWidgets('基础练习 u3l2：答错→回到学习→回到刚才那题，题号不变、「练」非未解锁（$tag）',
        (t) => _run(t, unit: 3, lesson: 2, apply: false, phase: 1, size: size));
    testWidgets('应用挑战 u7l5：答错→回到学习→回到刚才那题（$tag）',
        (t) => _run(t, unit: 7, lesson: 5, apply: true, phase: 1, size: size));
    testWidgets('闯（应用题组）u1l1：答错→回到学习→回到刚才那题，「闯」非未解锁（$tag）',
        (t) => _run(t, unit: 1, lesson: 1, apply: true, phase: 2, size: size));
  }

  testWidgets('学页没有 onBackToQuestion 时不显示该按钮（从课页进入的学页不变）', (t) async {
    final learn = _learn(3, 2);
    await t.pumpWidget(
      MaterialApp(
        home: LearnPage(title: '学', lesson: learn, onLearned: () {}),
      ),
    );
    await t.pumpAndSettle();
    expect(find.byKey(const Key('learn-back-to-question')), findsNothing);
  });

  testWidgets('对照：学页环节为 0（从课页进入）时「练」仍是未解锁——说明上面的断言有效', (t) async {
    final sem = t.ensureSemantics();
    await t.pumpWidget(
      MaterialApp(
        home: LearnPage(title: '学', lesson: _learn(3, 2), onLearned: () {}),
      ),
    );
    await t.pumpAndSettle();
    expect(
      t.getSemantics(find.byKey(const Key('lesson-phase-1'))).label,
      contains('未解锁'),
    );
    sem.dispose();
  });
}
