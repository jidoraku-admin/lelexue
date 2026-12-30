// MA-301（复查 P1）：基础练习、应用挑战、闯的选择关，答错后①可点「回到学习」跳到讲该点的屏；
// ②接着补做同点另一道备用题；③补做完回到原来的题号，不重复计分。三个入口用真实题库、真实学页数据。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/learn/learn_data.dart';
import 'package:lelexue_math/unit01/items_loader.dart';
import 'package:lelexue_math/unit01/unit01_loader.dart';
import 'package:lelexue_math/units/lesson_progress.dart';
import 'package:lelexue_math/units/unit_manifest.dart';
import 'package:material_ui/material_ui.dart';

const _g = 'assets/pep/g3a';

Future<String> _read(String f) => Future.value(File(f).readAsStringSync());

/// 本课知识点（目录里 lessons[no-1].kps）。
Set<String> _kps(int unit, int lesson) {
  final cat = File('$_g/catalog.json').readAsStringSync();
  final m = RegExp('"no": $unit,[\\s\\S]*?"lessons": \\[([\\s\\S]*?)\\n      \\]').firstMatch(cat)!;
  final lessons = RegExp(r'"no": (\d+),[\s\S]*?"kps": \[([^\]]*)\]')
      .allMatches(m.group(1)!);
  final l = lessons.firstWhere((e) => e.group(1) == '$lesson');
  return {
    for (final k in RegExp(r'k\d+').allMatches(l.group(2)!))
      'math.g3.v1.u${unit.toString().padLeft(2, '0')}.${k.group(0)}',
  };
}

LearnLesson _learn(int unit, int lesson) {
  final raw = File('$_g/learn/unit${unit.toString().padLeft(2, '0')}.json')
      .readAsStringSync();
  return parseLearnUnit(raw)['math.g3.v1.u${unit.toString().padLeft(2, '0')}.l${lesson.toString().padLeft(2, '0')}']!;
}

Future<void> _check(
  WidgetTester t, {
  required int unit,
  required int lesson,
  required bool apply,
  required Size size,
}) async {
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
  final variants = parseUnit01Items(
    filterItemsByKnowledgePoints(
      await _read(spec.dataFile!.replaceFirst('-items.json', '-variants.json')),
      kps,
    ),
    allowedGames: spec.allowedGames,
  );
  final learn = _learn(unit, lesson);
  final backs = <int>[];
  // 取第一道选择题（填空题没有选项，不在本用例里点）。
  final i = all.indexWhere((e) => !e.isFill);
  expect(i, greaterThanOrEqualTo(0));
  // 为让第 i 题排在最前，只用从 i 起的题（顺序题库、非随机）。
  final first = all[i];
  final samePoint = [
    for (final v in variants)
      if (v.kpId == first.kpId) v.prompt,
  ];
  expect(samePoint, isNotEmpty, reason: '${first.kpId} 要有备用题');

  await t.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Unit01Loader(
          unitNo: unit,
          applyOnly: apply,
          loadSource: apply ? null : () async => filterItemsByKnowledgePoints(await _read(file), kps),
          loadAsset: (f) async => filterItemsByKnowledgePoints(await _read(f), kps),
          learnLesson: learn,
          onBackToLearn: backs.add,
          initialIndex: i,
        ),
      ),
    ),
  );
  await t.pumpAndSettle();
  // 点不同的错选项：用 distractors 里第一个不是答案的。
  final wrong = first.distractors.firstWhere((d) => d != first.answer);
  final progress0 = (t.widget(find.byKey(const Key('item-progress'))) as Text).data;
  await t.ensureVisible(find.byKey(Key('option-$wrong')));
  await t.tap(find.byKey(Key('option-$wrong')));
  await t.pumpAndSettle();
  // ① 回到讲该点的屏，不是笼统的第 1 屏（该点没有专门屏时才回第 1 屏）。
  expect(find.byKey(const Key('learn-back')), findsOneWidget);
  await t.ensureVisible(find.byKey(const Key('learn-back')));
  await t.tap(find.byKey(const Key('learn-back')));
  await t.pumpAndSettle();
  expect(backs, [learn.screenFor(first.kpId)]);
  // ② 点「我知道了」后，紧接着是同点备用题，不是原题、不是顺序的下一题。
  await t.ensureVisible(find.text('我知道了'));
  await t.tap(find.text('我知道了'));
  await t.pumpAndSettle();
  expect(find.text('补做同一个点的另一道题'), findsOneWidget);
  expect(find.text(first.prompt), findsNothing);
  final shown = (t.widget(find.byKey(const Key('prompt'))) as Text).data;
  expect(samePoint, contains(shown));
  // 补做题答对 → 下一题；③ 回到顺序的下一题，题号只前进一格。
  final extraItem = variants.firstWhere((v) => v.prompt == shown);
  await t.ensureVisible(find.byKey(Key('option-${extraItem.answer}')));
  await t.tap(find.byKey(Key('option-${extraItem.answer}')));
  await t.pumpAndSettle();
  // 答对后会自动前进（或点「下一题」）；两种都接受。
  final next = find.byKey(const Key('math-next-item'));
  if (next.evaluate().isNotEmpty) {
    await t.ensureVisible(next);
    await t.tap(next);
  }
  await t.pump(const Duration(seconds: 10));
  await t.pumpAndSettle();
  final progress1 = (t.widget(find.byKey(const Key('item-progress'))) as Text).data;
  expect(find.text('补做同一个点的另一道题'), findsNothing);
  final n0 = int.parse(RegExp(r'第 (\d+) /').firstMatch(progress0!)!.group(1)!);
  final n1 = int.parse(RegExp(r'第 (\d+) /').firstMatch(progress1!)!.group(1)!);
  expect(n1, n0 + 1);
}

void main() {
  test('数据：每课每个知识点都有一屏真正讲它（不只出现在小检查和要点里），回去看落在那一屏', () {
    for (var u = 1; u <= 7; u++) {
      final raw = File('$_g/learn/unit0$u.json').readAsStringSync();
      for (final e in parseLearnUnit(raw).entries) {
        final lesson = e.value;
        for (final kp in lesson.kpNames.keys) {
          final at = lesson.screenFor(kp);
          final s = lesson.screens[at];
          expect(
            s.kps.contains(kp) && s.type != 'check' && s.type != 'keypoints',
            isTrue,
            reason: '${e.key} $kp 回到第 ${at + 1} 屏（${s.type}）没有讲它',
          );
        }
      }
    }
  });

  for (final size in const [Size(1905, 840), Size(360, 640)]) {
    final tag = '${size.width.toInt()}×${size.height.toInt()}';
    testWidgets('基础练习 u3l2 答错 → 回到讲该点的屏 → 同点备用题 → 题号只前进一格（$tag）',
        (t) => _check(t, unit: 3, lesson: 2, apply: false, size: size));
    testWidgets('应用挑战 u7l5 答错 → 回到讲该点的屏 → 同点备用题 → 题号只前进一格（$tag）',
        (t) => _check(t, unit: 7, lesson: 5, apply: true, size: size));
    testWidgets('闯的选择关（应用题组）u3l2 答错 → 回到讲该点的屏 → 同点备用题（$tag）',
        (t) => _check(t, unit: 3, lesson: 2, apply: true, size: size));
  }
}
