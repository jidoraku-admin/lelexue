// MA-105 凑数框选：判定、数据、页面。
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/sum_pick_judge.dart';
import 'package:lelexue_math/build/sum_pick_page.dart';
import 'package:material_ui/material_ui.dart';

const _files = [
  'assets/pep/g3a/data/math-g3-unit02-sum-pick-items.json',
  'assets/pep/g3a/data/math-g3-unit03-sum-pick-items.json',
  'assets/pep/g3a/data/math-g3-unit04-sum-pick-items.json',
  'assets/pep/g3a/data/math-g3-unit06-sum-pick-items.json',
  'assets/pep/g3a/data/math-g3-unit07-sum-pick-items.json',
];

List<SumPickItem> _load(String f) =>
    parseSumPickItems(File(f).readAsStringSync());

const _small = '''
{"groupSize":2,"items":[
{"id":"a1","itemType":"math.build","variant":"sum_pick","knowledgePoint":"math.g3.v1.u02.k001","prompt":"第一关","target":10,"rows":[[4,6],[7,3]],"needGroups":2,"solution":[[0,0,0,1],[1,0,1,1]],"hint":"提示","learned":{"title":"凑十","explain":"4+6=10"}},
{"id":"a2","itemType":"math.build","variant":"sum_pick","knowledgePoint":"math.g3.v1.u02.k001","prompt":"第二关","target":10,"rows":[[2,8],[5,5]],"needGroups":1,"solution":[[0,0,0,1]],"learned":{"title":"再凑十","explain":"2+8=10"}}
]}
''';

void main() {
  test('两课数据文件都能解析，solution 全部可过关', () {
    for (final f in _files) {
      expect(_load(f), isNotEmpty);
    }
  });

  test('第 2 单元凑数框选覆盖先乘后加与括号，共 5 关（X4：删去凑十类 sp001–005）', () {
    final items = _load(_files.first);
    expect(items.length, 5);
    final kps = items.map((i) => i.knowledgePointId).toSet();
    for (final k in ['k002', 'k003', 'k004']) {
      expect(kps.any((x) => x.endsWith(k)), isTrue, reason: k);
    }
  });

  test('第 3 单元凑数框选用单位进率凑 10、100、1000，共 7 关', () {
    final items = _load(_files[1]);
    expect(items.length, 7);
    expect(items.map((i) => i.target).toSet(), {10, 100, 1000});
  });

  test('第 6 单元凑数框选同分母凑 1，共 5 关，目标数是分母', () {
    final items = _load(_files[3]);
    expect(items.length, 5);
    expect(items.map((i) => i.target).toSet(), {5, 6, 8, 9, 10});
  });

  test('第 7 单元凑数框选数与运算复习，共 5 关，目标数都大于 0', () {
    final items = _load(_files[4]);
    expect(items.length, 5);
    for (final i in items) {
      expect(i.target, greaterThan(0));
    }
  });

  test('判定：至少两个数、和等于目标；已消的格子不再计', () {
    final item = parseSumPickItems(_small).first;
    expect(judgeSumPick(item, {}, const SumPickRect(0, 0, 0, 1)), isTrue);
    expect(judgeSumPick(item, {}, const SumPickRect(0, 0, 0, 0)), isFalse);
    expect(judgeSumPick(item, {}, const SumPickRect(0, 0, 1, 1)), isFalse);
    expect(
      judgeSumPick(item, {(0, 0)}, const SumPickRect(0, 0, 0, 1)),
      isFalse,
    );
  });

  test('解析：solution 凑不成目标数会被拒绝', () {
    final m = jsonDecode(_small) as Map<String, dynamic>;
    ((m['items'] as List).first as Map)['solution'] = [
      [0, 0, 1, 1],
    ];
    expect(() => parseSumPickItems(jsonEncode(m)), throwsFormatException);
  });

  testWidgets('页面：点两角框出 10 消掉，过两关后看到学到的内容', (t) async {
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SumPickPracticePage(
            items: parseSumPickItems(_small),
            groupSize: 2,
            playSound: false,
          ),
        ),
      ),
    );
    expect(find.byKey(const Key('sum-pick-tutorial')), findsOneWidget);
    Future<void> frame(int r0, int c0, int r1, int c1) async {
      await t.tap(find.byKey(Key('sum-pick-cell-$r0-$c0')));
      await t.pump();
      await t.tap(find.byKey(Key('sum-pick-cell-$r1-$c1')));
      await t.pump();
    }

    await frame(0, 0, 1, 1); // 4+6+7+3=20，多了
    expect(find.text('加起来多了，换个框法试试。'), findsOneWidget);
    await frame(0, 0, 0, 1);
    expect(find.text('凑成 10，消掉啦！'), findsOneWidget);
    expect(find.byKey(const Key('sum-pick-next')), findsNothing);
    await frame(1, 0, 1, 1);
    await t.tap(find.byKey(const Key('sum-pick-next')));
    await t.pump();
    expect(find.text('第二关'), findsOneWidget);
    await frame(0, 0, 0, 1);
    await t.tap(find.byKey(const Key('sum-pick-next')));
    await t.pump();
    expect(find.byKey(const Key('sum-pick-summary')), findsOneWidget);
    await t.tap(find.text('凑十'));
    await t.pumpAndSettle();
    expect(find.text('4+6=10'), findsOneWidget);
  });

  testWidgets('页面：滑动框选也能消掉', (t) async {
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SumPickPracticePage(
            items: parseSumPickItems(_small),
            groupSize: 2,
            playSound: false,
          ),
        ),
      ),
    );
    final from = t.getCenter(find.byKey(const Key('sum-pick-cell-0-0')));
    final to = t.getCenter(find.byKey(const Key('sum-pick-cell-0-1')));
    await t.dragFrom(from, to - from);
    await t.pump();
    expect(find.text('凑成 10，消掉啦！'), findsOneWidget);
  });
}
