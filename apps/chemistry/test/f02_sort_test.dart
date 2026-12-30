import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/sort_loader.dart';
import 'package:lelexue_chemistry/scoring/chemistry_scoring.dart';
import 'package:lelexue_chemistry/slices/f02_sort/sort_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/game_kit/engines.dart';
import 'package:shared/game_kit/game_kit.dart';
import 'package:shared/widgets/widgets.dart';

List<SortQuestion> _load() => parseSortQuestions(
  File('assets/rj/g9a/data/chemistry_unit2_sort.json').readAsStringSync(),
);

/// 把引擎当前顺序整理成目标顺序（selection 式换位，不依赖锁定）。
void _arrange(SortEngine e, List<String> target) {
  for (var i = 0; i < target.length; i++) {
    final from = e.order.indexOf(target[i]);
    if (from != i) e.swap(from, i);
  }
}

void main() {
  test('其余单元排序题数据通过校验且引擎可启动', () {
    final qs = parseSortQuestions(
      File('assets/rj/g9a/data/chemistry_more_sort.json').readAsStringSync(),
    );
    expect(qs.length, 8);
    for (final q in qs) {
      final e = SortEngine()..start(q.toConfig(onAnswer: (_) {}));
      expect(e.order.length, q.items.length);
      expect(q.safety, isNotEmpty);
      for (final c in q.critical) {
        expect(q.items.any((i) => i.id == c), isTrue);
      }
    }
  });

  test('数据通过校验且两道题的引擎可启动', () {
    final qs = _load();
    expect(qs.length, 2);
    for (final q in qs) {
      final e = SortEngine()..start(q.toConfig(onAnswer: (_) {}));
      expect(e.order.length, q.items.length);
      expect(q.safety, isNotEmpty);
      expect(q.criticalTip, isNotEmpty);
    }
  });

  test('安全步骤错位上报 misplacedCritical，改正后完成；两次作答事件', () {
    final q = _load()[0];
    final answers = <bool>[];
    final results = <SortResult>[];
    final e = SortEngine()
      ..start(
        q.toConfig(
          onAnswer: (a) => answers.add(a.correct),
          onResult: results.add,
        ),
      );
    final wrong = [...q.expectedOrder];
    final t = wrong[5];
    wrong[5] = wrong[6];
    wrong[6] = t; // 熄灯与移出导管互换
    _arrange(e, wrong);
    final bad = e.submit();
    expect(bad.completed, isFalse);
    expect(bad.misplacedCritical.toSet(), {'s6', 's7'});
    // 锁定了在位项后，只有未锁定项可动。
    final free = e.order.where((id) => !e.isLocked(id)).toList();
    expect(free.toSet(), {'s6', 's7'});
    _arrange(e, [...q.expectedOrder]);
    expect(e.submit().completed, isTrue);
    expect(answers, [false, true]);
    expect(results.length, 2);
  });

  test('含剂量标签、id 不一致、加热无 safety 均被拒绝', () {
    String raw(String label, String order, String safety, String title) =>
        '{"sorts":[{"id":"x","knowledgePointId":"k","level":2,"title":"$title",'
        '"explain":"e","safety":"$safety","options":[{"id":"a","label":"$label"},'
        '{"id":"b","label":"乙"},{"id":"c","label":"丙"}],'
        '"answer":{"order":$order},"extra":{"critical":[]}}]}';
    expect(
      () => parseSortQuestions(raw('取 20 mL 水', '["a","b","c"]', '', 't')),
      throwsFormatException,
    );
    expect(
      () => parseSortQuestions(raw('甲', '["a","b","z"]', '', 't')),
      throwsFormatException,
    );
    expect(
      () => parseSortQuestions(raw('甲', '["a","b","c"]', '', '加热')),
      throwsFormatException,
    );
    expect(parseSortQuestions(raw('甲', '["a","b","c"]', '小心', '加热')).length, 1);
  });

  testWidgets('页面：先读安全提示，再显示排序区', (tester) async {
    final q = _load()[0];
    await tester.pumpWidget(
      MaterialApp(
        home: SortPage(
          scoring: ChemistryScoring(userId: UserId('u')),
          question: q,
        ),
      ),
    );
    expect(find.textContaining('安全提示'), findsOneWidget);
    await tester.tap(find.text('我读完了'));
    await tester.pump();
    expect(find.text('仅作教材实验示意，不在家操作'), findsOneWidget);
    expect(find.text('检查'), findsOneWidget);
  });

  testWidgets('页面：排对后走到结算页，有乐乐、星级、下一步', (tester) async {
    final q = _load()[0];
    await tester.pumpWidget(
      MaterialApp(
        home: SortPage(
          scoring: ChemistryScoring(userId: UserId('u')),
          question: q,
        ),
      ),
    );
    await tester.tap(find.text('我读完了'));
    await tester.pump();
    final label = {for (final i in q.items) i.id: i.label};
    for (var i = 0; i < q.expectedOrder.length; i++) {
      final ids = q.expectedOrder;
      final ys = {
        for (final id in ids) id: tester.getCenter(find.text(label[id]!)).dy,
      };
      final cur = ids.toList()..sort((a, b) => ys[a]!.compareTo(ys[b]!));
      final from = cur.indexOf(ids[i]);
      if (from != i) {
        await tester.tap(find.text(label[ids[i]]!));
        await tester.pump();
        await tester.tap(find.text(label[cur[i]]!));
        await tester.pump();
      }
    }
    await tester.tap(find.text('检查'));
    await tester.pump();
    expect(find.byKey(const Key('chem-settlement')), findsOneWidget);
    expect(find.byType(Mascot), findsOneWidget);
    expect(find.byType(LxStars), findsOneWidget);
    expect(find.text('完成，回到课'), findsOneWidget);
    // 决定 0094 补充：步骤排序结算页 golden 图。
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/sort_settlement.png'),
    );
  });

  testWidgets('页面：排错时指出哪几步不在位，并说明至少 2 星', (tester) async {
    final q = _load()[0];
    await tester.pumpWidget(
      MaterialApp(
        home: SortPage(
          scoring: ChemistryScoring(userId: UserId('u')),
          question: q,
        ),
      ),
    );
    await tester.tap(find.text('我读完了'));
    await tester.pump();
    await tester.tap(find.text('检查'));
    await tester.pump();
    expect(find.textContaining('这几步还不在位'), findsOneWidget);
    expect(find.textContaining('至少 2 星'), findsOneWidget);
  });
}
