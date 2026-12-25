// MA-61 R6：展开图折叠——折叠模拟、判定、数据、页面。
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/net_judge.dart';
import 'package:lelexue_math/build/net_page.dart';
import 'package:lelexue_math/mastery/mastery_tracker.dart';
import 'package:material_ui/material_ui.dart';

const _path = 'assets/pep/g3a/data/math-g3-unit01-net-items.json';

List<NetItem> _all() => parseNetItems(File(_path).readAsStringSync());

Map<String, dynamic> _rawFirst() =>
    (jsonDecode(File(_path).readAsStringSync())
            as Map<String, dynamic>)['items'][0]
        as Map<String, dynamic>;

String _wrap(Map<String, dynamic> item) => jsonEncode({
  'items': [item],
});

List<NetCell> _cells(List<List<int>> rc) => [
  for (final p in rc) NetCell(p[0], p[1]),
];

NetItem _foldable() => _all().firstWhere((i) => i.foldable);
NetItem _unfoldable() => _all().firstWhere((i) => !i.foldable);

Future<void> _pump(
  WidgetTester t,
  List<NetItem> items, {
  MasteryTracker? tracker,
}) async {
  t.view.physicalSize = const Size(900, 2400);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: NetPracticePage(items: items, groupSize: 5, tracker: tracker),
      ),
    ),
  );
}

Future<void> _tapKey(WidgetTester t, String key) async {
  await t.tap(find.byKey(Key(key)));
  await t.pump();
}

String _fb(WidgetTester t) =>
    t.widget<Text>(find.byKey(const Key('net-feedback'))).data!;

/// 把一题的面片按 [target] 全部放好。
Future<void> _place(
  WidgetTester t,
  NetItem item,
  Map<String, String> target,
) async {
  for (final e in target.entries) {
    if (e.key == item.fixedPiece) continue;
    await _tapKey(t, 'net-piece-${e.key}');
    await _tapKey(t, 'net-slot-${e.value}');
  }
}

void main() {
  group('折叠模拟', () {
    test('十字形 1-4-1 能折，6 个面各不相同', () {
      final cells = _cells([
        [0, 1],
        [1, 0],
        [1, 1],
        [1, 2],
        [1, 3],
        [2, 1],
      ]);
      final r = foldLayout(cells, 2)!;
      expect(r.values.toSet().length, 6);
      expect(r[2], 'bottom');
    });
    test('田字形、一排五个都折不成盒（任取起点）', () {
      final tian = _cells([
        [0, 0],
        [0, 1],
        [1, 0],
        [1, 1],
        [2, 0],
        [3, 0],
      ]);
      final five = _cells([
        [0, 0],
        [1, 0],
        [1, 1],
        [1, 2],
        [1, 3],
        [1, 4],
      ]);
      for (var r = 0; r < 6; r++) {
        expect(foldLayout(tian, r), isNull);
        expect(foldLayout(five, r), isNull);
      }
    });
    test('11 种正方体展开图全部能折，其余同面积的摆法不能', () {
      // 用数据驱动的方式枚举：6 格连通图形（hexomino）里，折得成盒的恰为 11 种（去掉旋转翻转后）。
      final foldable = <String>{};
      final seen = <String>{};
      String norm(List<List<int>> c) {
        final minR = c.map((e) => e[0]).reduce((a, b) => a < b ? a : b);
        final minC = c.map((e) => e[1]).reduce((a, b) => a < b ? a : b);
        final s = c.map((e) => [e[0] - minR, e[1] - minC]).toList()
          ..sort((a, b) => a[0] != b[0] ? a[0] - b[0] : a[1] - b[1]);
        return s.map((e) => '${e[0]},${e[1]}').join(';');
      }

      List<List<int>> variant(List<List<int>> c, int k) {
        var cur = c;
        for (var i = 0; i < k % 4; i++) {
          cur = [
            for (final e in cur) [e[1], -e[0]],
          ];
        }
        if (k >= 4) {
          cur = [
            for (final e in cur) [e[0], -e[1]],
          ];
        }
        return cur;
      }

      String canon(List<List<int>> c) {
        final forms = [for (var k = 0; k < 8; k++) norm(variant(c, k))]..sort();
        return forms.first;
      }

      var shapes = <String, List<List<int>>>{
        '0,0': [
          [0, 0],
        ],
      };
      for (var n = 1; n < 6; n++) {
        final next = <String, List<List<int>>>{};
        for (final c in shapes.values) {
          for (final e in c) {
            for (final d in const [
              [0, 1],
              [0, -1],
              [1, 0],
              [-1, 0],
            ]) {
              final p = [e[0] + d[0], e[1] + d[1]];
              if (c.any((q) => q[0] == p[0] && q[1] == p[1])) continue;
              final grown = [...c, p];
              next.putIfAbsent(canon(grown), () => grown);
            }
          }
        }
        shapes = next;
      }
      expect(shapes.length, 35); // 六连方共 35 种
      for (final entry in shapes.entries) {
        if (seen.add(entry.key) && foldLayout(_cells(entry.value), 0) != null) {
          foldable.add(entry.key);
        }
      }
      expect(foldable.length, 11);
    });
  });

  group('判定', () {
    test('按 faces 放对判对，没有落空', () {
      final it = _foldable();
      final r = judgeNet(it, it.faces);
      expect(r.correct, isTrue);
      expect(r.uncoveredFaces, isEmpty);
    });
    test('漏放一片：判错并只报落空的那一面', () {
      final it = _foldable();
      final p = it.faces.keys.firstWhere((k) => k != it.fixedPiece);
      final partial = {...it.faces}..remove(p);
      final r = judgeNet(it, partial);
      expect(r.correct, isFalse);
      expect(r.uncoveredFaces, [it.faces[p]]);
    });
    test('对面形状相同的两片互换，判对（equivalentPlacements）', () {
      final it = _foldable();
      expect(it.equivalentPlacements, isNotEmpty);
      for (final eq in it.equivalentPlacements) {
        expect(judgeNet(it, eq).correct, isTrue);
      }
    });
    test('MA-102：左右互换、前后互换（形状相同）都判对', () {
      final it = _foldable();
      Map<String, String> swapped(Map<String, String> m) => {
        for (final e in it.faces.entries) e.key: m[e.value] ?? e.value,
      };
      String shapeAt(String f) => it.pieces
          .firstWhere(
            (p) => p.id == it.faces.keys.firstWhere((k) => it.faces[k] == f),
          )
          .shape;
      if (shapeAt('left') == shapeAt('right')) {
        expect(
          judgeNet(it, swapped({'left': 'right', 'right': 'left'})).correct,
          isTrue,
        );
      }
      if (shapeAt('front') == shapeAt('back')) {
        expect(
          judgeNet(it, swapped({'front': 'back', 'back': 'front'})).correct,
          isTrue,
        );
      }
    });
    test('互换相邻面的两片判错', () {
      final it = _foldable();
      final keys = it.faces.keys.where((k) => k != it.fixedPiece).toList();
      final a = keys.firstWhere(
        (k) => it.faces[k] != 'top' && it.faces[k] != 'bottom',
      );
      final b = keys.firstWhere((k) => it.faces[k] == 'top');
      final bad = {...it.faces, a: 'top', b: it.faces[a]!};
      expect(judgeNet(it, bad).correct, isFalse);
    });
    test('折不成盒的图：只有「折不成盒」判对', () {
      final it = _unfoldable();
      expect(judgeCannotFold(it), isTrue);
      expect(judgeCannotFold(_foldable()), isFalse);
    });
  });

  group('数据', () {
    test('asset 能解析，≥8 题，≥2 种展开图形态，含不能折的干扰图', () {
      final items = _all();
      expect(items.length, greaterThanOrEqualTo(8));
      expect(items.map((i) => i.id).toSet().length, items.length);
      expect(items.where((i) => !i.foldable), isNotEmpty);
      // 形态：不同的行数×列数×各行片数签名。
      final forms = <String>{};
      for (final i in items.where((i) => i.foldable)) {
        final rows = <int, int>{};
        for (final c in i.layout.values) {
          rows[c.row] = (rows[c.row] ?? 0) + 1;
        }
        final keys = rows.keys.toList()..sort();
        forms.add(keys.map((k) => rows[k]).join('-'));
      }
      // 课本 p5 第 4 题只有 1-4-1 与 3-3 两类能折的（MA-134 去掉了课本没有的 2-3-1、2-2-2）。
      expect(forms.length, greaterThanOrEqualTo(2));
      for (final i in items.where((i) => i.foldable)) {
        expect(judgeNet(i, i.faces).correct, isTrue, reason: i.id);
      }
    });
    test('面数不是 6：抛 FormatException', () {
      final raw = _rawFirst();
      (raw['pieces'] as List).removeLast();
      expect(() => parseNetItems(_wrap(raw)), throwsFormatException);
    });
    test('faces 与按 layout 折叠结果不一致：抛 FormatException', () {
      final raw = _rawFirst();
      final faces = Map<String, dynamic>.from(raw['faces'] as Map);
      final ks = faces.keys.where((k) => k != raw['fixedPiece']).toList();
      final t = faces[ks[0]];
      faces[ks[0]] = faces[ks[1]];
      faces[ks[1]] = t;
      raw['faces'] = faces;
      raw['equivalentPlacements'] = [];
      expect(() => parseNetItems(_wrap(raw)), throwsFormatException);
    });
    test('标为不能折却能折：抛 FormatException', () {
      final raw = _rawFirst();
      raw['foldable'] = false;
      raw.remove('faces');
      expect(() => parseNetItems(_wrap(raw)), throwsFormatException);
    });
    test('solid 非法、variant 非法：抛 FormatException', () {
      final a = _rawFirst()..['solid'] = 'sphere';
      expect(() => parseNetItems(_wrap(a)), throwsFormatException);
      final b = _rawFirst()..['variant'] = 'build';
      expect(() => parseNetItems(_wrap(b)), throwsFormatException);
    });
    test('相对的面形状不同：抛 FormatException', () {
      final raw = _rawFirst();
      final pieces = raw['pieces'] as List;
      final fixed = raw['fixedPiece'];
      (pieces.firstWhere((p) => p['id'] == fixed) as Map)['shape'] = '怪形';
      expect(() => parseNetItems(_wrap(raw)), throwsFormatException);
    });
    test('另一课 fixture：同一份代码，只换数据', () {
      final raw = _rawFirst()..['id'] = 'other.1';
      final items = parseNetItems(_wrap(raw));
      expect(items.single.id, 'other.1');
    });
  });

  group('页面', () {
    testWidgets('放对 5 片并「折起来」：折成盒，记 1 次答对', (t) async {
      final it = _foldable();
      final tracker = MasteryTracker();
      await _pump(t, [it], tracker: tracker);
      await _place(t, it, it.faces);
      await _tapKey(t, 'net-fold');
      expect(_fb(t), '折成盒啦！');
      expect(tracker.totalCorrect, 1);
      expect(find.byKey(const Key('net-next')), findsOneWidget);
    });
    testWidgets('等价放法（对面互换）也判对', (t) async {
      final it = _foldable();
      await _pump(t, [it]);
      await _place(t, it, it.equivalentPlacements.first);
      await _tapKey(t, 'net-fold');
      expect(_fb(t), '折成盒啦！');
    });
    testWidgets('漏放一片：反馈说哪一面还没盖住，不说该放哪片', (t) async {
      final it = _foldable();
      final tracker = MasteryTracker();
      await _pump(t, [it], tracker: tracker);
      final missing = it.faces.entries.firstWhere(
        (e) => e.key != it.fixedPiece,
      );
      await _place(t, it, {...it.faces}..remove(missing.key));
      await _tapKey(t, 'net-fold');
      expect(_fb(t), contains('这一面还没盖住'));
      expect(_fb(t), contains(netFaceLabel[missing.value]!));
      expect(tracker.totalCorrect, 0);
      expect(tracker.totalAttempts, 1);
      expect(find.byKey(const Key('net-hint')), findsOneWidget);
    });
    testWidgets('放置说明写明点片再点盒面；选中后空盒面亮起', (t) async {
      final it = _foldable();
      await _pump(t, [it]);
      expect(find.byKey(const Key('net-howto')), findsOneWidget);
      final p = it.faces.keys.firstWhere((k) => k != it.fixedPiece);
      await _tapKey(t, 'net-piece-$p');
      expect(
        t.widget<Text>(find.byKey(const Key('net-howto'))).data,
        contains('已选中'),
      );
    });
    testWidgets('放到盒面后，展开图上的那一片标出「→面名」', (t) async {
      final it = _foldable();
      await _pump(t, [it]);
      final p = it.faces.keys.firstWhere((k) => k != it.fixedPiece);
      final face = it.faces[p]!;
      await _tapKey(t, 'net-piece-$p');
      await _tapKey(t, 'net-slot-$face');
      expect(
        find.descendant(
          of: find.byKey(Key('net-piece-$p')),
          matching: find.textContaining('→${netFaceLabel[face]}'),
        ),
        findsOneWidget,
      );
    });
    testWidgets('折对时播折叠动画并出现折好的盒子', (t) async {
      final it = _foldable();
      await _pump(t, [it]);
      await _place(t, it, it.faces);
      await _tapKey(t, 'net-fold');
      await t.pump(const Duration(milliseconds: 500));
      expect(
        find.byKey(
          Key(
            'net-folding-${it.faces.keys.firstWhere((k) => k != it.fixedPiece)}',
          ),
        ),
        findsOneWidget,
      );
      await t.pump(const Duration(seconds: 2));
      expect(find.byKey(const Key('net-folded-box')), findsOneWidget);
    });
    testWidgets('互换两片：图上标出放错的片、重叠的两个面', (t) async {
      final it = _foldable();
      await _pump(t, [it]);
      final ids = it.faces.keys.where((k) => k != it.fixedPiece).toList();
      final a = ids[0], b = ids[1];
      final swapped = {...it.faces, a: it.faces[b]!, b: it.faces[a]!};
      final r = judgeNet(it, {for (final k in ids) k: swapped[k]!});
      if (r.correct) return; // 对称互换视为等价
      await _place(t, it, swapped);
      await _tapKey(t, 'net-fold');
      expect(find.byKey(Key('net-wrong-$a')), findsOneWidget);
      expect(find.textContaining('折起来会叠在一起'), findsWidgets);
    });
    testWidgets('漏放：标出缺的面', (t) async {
      final it = _foldable();
      await _pump(t, [it]);
      final missing = it.faces.entries.firstWhere(
        (e) => e.key != it.fixedPiece,
      );
      await _place(t, it, {...it.faces}..remove(missing.key));
      await _tapKey(t, 'net-fold');
      expect(find.byKey(Key('net-missing-${missing.value}')), findsOneWidget);
    });
    testWidgets('点已放的盒面可取回；再放别处', (t) async {
      final it = _foldable();
      await _pump(t, [it]);
      final p = it.faces.keys.firstWhere((k) => k != it.fixedPiece);
      await _tapKey(t, 'net-piece-$p');
      await _tapKey(t, 'net-slot-top');
      expect(
        t
            .widget<Text>(
              find.descendant(
                of: find.byKey(const Key('net-slot-top')),
                matching: find.byType(Text),
              ),
            )
            .data,
        contains('\n'),
      );
      await _tapKey(t, 'net-slot-top'); // 取回
      expect(
        t
            .widget<Text>(
              find.descendant(
                of: find.byKey(const Key('net-slot-top')),
                matching: find.byType(Text),
              ),
            )
            .data,
        '上面',
      );
    });
    testWidgets('折不成盒的图：点「折不成盒」判对；点「折起来」判错', (t) async {
      final it = _unfoldable();
      final tracker = MasteryTracker();
      await _pump(t, [it, it], tracker: tracker);
      expect(find.byKey(const Key('net-box')), findsNothing);
      await _tapKey(t, 'net-fold');
      expect(_fb(t), contains('叠'));
      await _tapKey(t, 'net-cannot');
      expect(_fb(t), '没错，这张折不成盒。');
      expect(tracker.totalAttempts, 1); // 只记第一次
      expect(tracker.totalCorrect, 0);
    });
    testWidgets('可折的图点「折不成盒」判错', (t) async {
      final it = _foldable();
      await _pump(t, [it]);
      await _tapKey(t, 'net-cannot');
      expect(find.byKey(const Key('net-next')), findsNothing);
      expect(_fb(t), contains('再折一折'));
    });
    testWidgets('答完一组显示小结与休息提示', (t) async {
      final it = _unfoldable();
      await _pump(t, [it]);
      await _tapKey(t, 'net-cannot');
      await _tapKey(t, 'net-next');
      expect(find.byKey(const Key('net-summary')), findsOneWidget);
      expect(find.textContaining('休息'), findsOneWidget);
    });
  });
}
