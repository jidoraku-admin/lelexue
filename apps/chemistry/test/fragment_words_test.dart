import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/fragment_words_model.dart';
import 'package:lelexue_chemistry/scoring/chemistry_scoring.dart';
import 'package:lelexue_chemistry/slices/fragment_words/fragment_words_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/widgets/widgets.dart';

List<FragmentLevel> _levels() => parseFragmentLevels(
  File('assets/rj/g9a/data/chemistry_fragment_words.json').readAsStringSync(),
);

void main() {
  test('数据：化学式与名称拼写正确，碎片池数量对', () {
    final lv = _levels();
    expect(lv.length, greaterThanOrEqualTo(2));
    final texts = {
      for (final l in lv)
        for (final t in l.targets) t.id: t.text,
    };
    expect(texts['name-h2o2'], '过氧化氢');
    expect(texts['name-mno2'], '二氧化锰');
    for (final id in [
      'h2o2',
      'kmno4',
      'k2mno4',
      'no2-u2k6b',
      'o3-u2k6b',
      'co-u2k6',
    ]) {
      expect(texts.containsKey(id), isFalse, reason: '$id 第二单元超纲化学式已换成名称');
    }
    expect(texts['co2'], 'CO₂');
    expect(texts['fe3o4'], 'Fe₃O₄');
    expect(texts['name-fe3o4'], '四氧化三铁');
    for (final l in lv) {
      final need = l.targets.fold<int>(0, (a, t) => a + t.answer.length);
      expect(l.pool.length, need + l.extraFragments.length);
    }
  });

  test('数据：元素符号不被拆成单个字母（Mg、Na、Cl、Al 为整块）', () {
    for (final l in _levels()) {
      for (final t in l.targets) {
        expect(
          t.answer.any((a) => RegExp(r'^[a-z]$').hasMatch(a)),
          isFalse,
          reason: '${l.id}/${t.id} 含被拆开的小写字母碎片',
        );
      }
    }
    final u = _levels().firstWhere((l) => l.id == 'fw-u04-k008');
    final m = {for (final t in u.targets) t.id: t.text};
    expect(m['mgo-u4k8'], 'MgO');
    expect(m['nacl-u4k8'], 'NaCl');
    expect(m['al2o3-u4k8'], 'Al₂O₃');
  });

  test('判定：顺序须一致，未凑够不判', () {
    final t = _levels().first.targets.first; // 过氧化氢
    expect(judgeFragments(t, ['过', '氧']), FragmentVerdict.incomplete);
    expect(judgeFragments(t, ['过', '氧', '化', '氢']), FragmentVerdict.correct);
    expect(judgeFragments(t, ['氧', '过', '化', '氢']), FragmentVerdict.wrong);
  });

  test('数据校验：缺字段报错', () {
    expect(() => parseFragmentLevels('{"levels": []}'), throwsFormatException);
    expect(() => parseFragmentLevels('{"x":1}'), throwsFormatException);
  });

  testWidgets('页面：拼错放回并提示，拼对划掉，全部拼完出现学到内容', (t) async {
    final s = ChemistryScoring(userId: UserId('u'));
    final l = _levels().first;
    final pool = l.pool;
    await t.binding.setSurfaceSize(const Size(500, 1600));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(
      MaterialApp(
        home: FragmentWordsPage(scoring: s, level: l),
      ),
    );
    expect(find.byKey(const Key('fw-finger')), findsOneWidget);
    // 碎片是小块，不是整宽竖条（重玩 12-25 第二批）。
    expect(t.getSize(find.byKey(const Key('fw-frag-0'))).width, lessThan(150));
    expect(find.byKey(const Key('fw-glow')), findsOneWidget);
    // C-IN-86：碎片池每行 3 列，前 3 块同一行、第 4 块在下一行。
    final ys = [
      for (var k = 0; k < 4; k++)
        t.getTopLeft(find.byKey(Key('fw-frag-$k'))).dy,
    ];
    // 发光圈的 3px 内边距允许有小偏差。
    expect(ys[0], closeTo(ys[1], 4));
    expect(ys[1], closeTo(ys[2], 4));
    expect(ys[3], greaterThan(ys[2] + 20));

    Future<void> spell(List<String> seq) async {
      final used = <int>{};
      for (final f in seq) {
        final i = [
          for (var k = 0; k < pool.length; k++)
            if (pool[k] == f && !used.contains(k)) k,
        ].first;
        used.add(i);
        await t.tap(find.byKey(Key('fw-frag-$i')));
        await t.pump();
      }
    }

    // 目标 1 过氧化氢：先拼错。
    await spell(['氧', '过', '化', '氢']);
    expect(find.byKey(const Key('fw-note')), findsOneWidget);
    expect(find.text('已拼好 0/4 个'), findsOneWidget);

    for (final tg in l.targets) {
      await t.tap(find.byKey(Key('fw-target-${tg.id}')));
      await t.pump();
      await spell(tg.answer);
    }
    // 走到结算页：乐乐、星级、下一步；第一个目标先拼错，一次答对 3/4。
    expect(find.byKey(const Key('chem-settlement')), findsOneWidget);
    expect(find.byType(Mascot), findsOneWidget);
    expect(find.byType(LxStars), findsOneWidget);
    expect(find.text('完成，回到课'), findsOneWidget);
    expect(find.textContaining('一次答对 3 /'), findsOneWidget);
    // 决定 0094 补充：结算页 golden 图，证明乐乐、星级、下一步已渲染。
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/fragment_words_settlement.png'),
    );
  });
}
