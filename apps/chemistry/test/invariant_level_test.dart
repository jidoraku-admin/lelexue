import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/pour_sort_model.dart';
import 'package:lelexue_chemistry/scoring/chemistry_scoring.dart';
import 'package:lelexue_chemistry/slices/pour_sort/invariant_level_page.dart';
import 'package:shared/core/core.dart';

PourLevel _level() => parsePourLevels(
  File('assets/rj/g9a/data/chemistry_pour_sort.json').readAsStringSync(),
).firstWhere((l) => l.id == 'ps-u05-k002');

Future<void> _pump(WidgetTester t) async {
  t.view.physicalSize = const Size(390, 1500);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    MaterialApp(
      home: InvariantLevelPage(
        scoring: ChemistryScoring(
          userId: UserId('u'),
          reviewInterval: const Duration(days: 3),
        ),
        level: _level(),
      ),
    ),
  );
}

Future<void> _tap(WidgetTester t, String key) async {
  await t.tap(find.byKey(Key(key)));
  await t.pump();
}

String _val(WidgetTester t, String row, int col) =>
    t.widget<Text>(find.byKey(Key('inv-val-$row-$col'))).data!;

/// 做完反应一：水通电。
Future<void> _doWater(WidgetTester t) async {
  await _tap(t, 'inv-split-all');
  await _tap(t, 'inv-make-0');
  await _tap(t, 'inv-make-1');
}

/// 做完反应二：氢气在氯气中燃烧。
Future<void> _doHcl(WidgetTester t) async {
  await _tap(t, 'inv-tab-1');
  await _tap(t, 'inv-split-all');
  await _tap(t, 'inv-make-0');
}

const _bucketOf = {
  'atype': 'same',
  'anum': 'same',
  'etype': 'same',
  'tmass': 'same',
  'mtype': 'diff',
  'stype': 'diff',
  'mnum': 'maybe',
};

void main() {
  test('「变与不变」数据：mode=invariant，七项都有提示行，两个反应原子守恒', () {
    final l = _level();
    expect(l.mode, 'invariant');
    expect(l.items.length, 7);
    expect(l.reactions.length, 2);
    expect({for (final i in l.items) i.bottleId}, {'same', 'diff', 'maybe'});
    for (final i in l.items) {
      expect(i.hint, isNotEmpty);
      expect(i.row, i.id);
      // 提示只让学生去看读数，不能把答案说出来。
      for (final b in l.bottles) {
        expect(i.hint.contains(b.name), isFalse, reason: i.id);
      }
      expect(_bucketOf[i.id], i.bottleId, reason: i.id);
    }
    // 分子数目「可能改变」：一个反应变，一个反应不变。
    int n(List<InvMolecule> m) => m.fold(0, (a, x) => a + x.count);
    expect(n(l.reactions[0].before) != n(l.reactions[0].after), isTrue);
    expect(n(l.reactions[1].before) == n(l.reactions[1].after), isTrue);
  });

  test('反应前后原子个数不相等的数据被拒绝', () {
    final raw = File('assets/rj/g9a/data/chemistry_pour_sort.json')
        .readAsStringSync();
    // 把水通电的氧气改成 2 个：氧原子 2 ≠ 4，必须报错。
    final bad = raw.replaceFirstMapped(
      RegExp(r'("formula": "O₂",\s*"atoms": \{\s*"O": 2\s*\},\s*"n": )1'),
      (m) => '${m[1]}2',
    );
    expect(bad, isNot(raw));
    expect(() => parsePourLevels(bad), throwsFormatException);
  });

  testWidgets('先做反应一：读数跟着操作变，反应二在反应一做完后才能点', (t) async {
    await _pump(t);
    expect(
      t.widget<ChoiceChip>(find.byKey(const Key('inv-tab-1'))).onSelected,
      isNull,
    );
    // 还没拆就想拼：提示原子不够。
    await _tap(t, 'inv-make-0');
    expect(find.textContaining('原子还不够拼'), findsOneWidget);
    expect(_val(t, 'mnum', 0), '2 个');
    // 点一个水分子：拆成原子，分子个数少一个，原子总数不变。
    await _tap(t, 'inv-mol-0-0-0');
    expect(_val(t, 'mnum', 1), '1 个');
    expect(_val(t, 'anum', 1), '氢 4，氧 2');
    expect(_val(t, 'tmass', 1), '36');
    await _doWater(t);
    expect(_val(t, 'mtype', 1), 'H₂、O₂');
    expect(_val(t, 'stype', 1), '氢气、氧气');
    expect(_val(t, 'mnum', 1), '3 个');
    expect(_val(t, 'atype', 0), _val(t, 'atype', 1));
    expect(_val(t, 'tmass', 0), _val(t, 'tmass', 1));
    expect(
      t.widget<ChoiceChip>(find.byKey(const Key('inv-tab-1'))).onSelected,
      isNotNull,
    );
    // 反应二：分子个数前后一样。
    await _doHcl(t);
    // 两个反应都做完后，读数表并排显示四列：反应1前、反应1后、反应2前、反应2后。
    expect(_val(t, 'mnum', 0), '2 个');
    expect(_val(t, 'mnum', 1), '3 个');
    expect(_val(t, 'mnum', 2), '2 个');
    expect(_val(t, 'mnum', 3), '2 个');
    expect(_val(t, 'tmass', 2), '73');
    expect(_val(t, 'tmass', 3), '73');
    expect(find.byKey(const Key('inv-card-mnum')), findsOneWidget);
  });

  testWidgets('做反应之前没有分类的卡片；放错只提示去看哪一行读数', (t) async {
    await _pump(t);
    expect(find.byKey(const Key('inv-card-mnum')), findsNothing);
    await _doWater(t);
    expect(find.byKey(const Key('inv-card-mnum')), findsNothing);
    await _doHcl(t);
    // 分子数目放进「一定不变」：错。
    await _tap(t, 'inv-card-mnum');
    await _tap(t, 'inv-bucket-same');
    final note = t.widget<Text>(find.byKey(const Key('inv-note'))).data!;
    expect(note, contains('分子个数'));
    expect(note, isNot(contains('可能改变')));
    expect(find.byKey(const Key('inv-card-mnum')), findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/invariant_level_sort.png'),
    );
    await _tap(t, 'inv-card-mnum');
    await _tap(t, 'inv-bucket-maybe');
    expect(find.byKey(const Key('inv-card-mnum')), findsNothing);
    expect(find.textContaining('2 个分子变成 3 个'), findsOneWidget);
  });

  testWidgets('七项都放对走到结算页', (t) async {
    await _pump(t);
    await _doWater(t);
    await _doHcl(t);
    for (final e in _bucketOf.entries) {
      await _tap(t, 'inv-card-${e.key}');
      await _tap(t, 'inv-bucket-${e.value}');
    }
    expect(find.byKey(const Key('chem-settlement')), findsOneWidget);
  });
}
