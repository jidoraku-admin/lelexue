// MA-197：线的延伸改版「手电筒与尺子」——五种玩法逐种玩到底、两种屏宽、读屏点按、拖手柄、结算页。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/geometry_judge.dart';
import 'package:lelexue_math/build/geometry_page.dart';
import 'package:lelexue_math/mastery/mastery_tracker.dart';
import 'package:material_ui/material_ui.dart';

const _path = 'assets/pep/g3a/data/math-g3-unit05-geometry-items.json';

List<GeometryItem> _all() => parseGeometryItems(File(_path).readAsStringSync());

String _item(Map<String, Object?> over) {
  final base = <String, Object?>{
    'id': 'x',
    'itemType': 'math.build',
    'variant': 'extend',
    'knowledgePoint': 'math.g3.v1.u05.k001',
    'prompt': 'p',
    'targetKind': 'ray',
    'rayDirection': 'left',
  }..addAll(over);
  return jsonEncodeLoose(base);
}

String jsonEncodeLoose(Map<String, Object?> m) {
  String v(Object? o) {
    if (o is String) return '"$o"';
    if (o == null) return 'null';
    if (o is Map) {
      return '{${o.entries.map((e) => '"${e.key}":${v(e.value)}').join(',')}}';
    }
    return '$o';
  }

  return v(m);
}

String _doc(List<String> items, {int group = 5}) =>
    '{"groupSize":$group,"items":[${items.join(',')}]}';

Future<void> _pump(
  WidgetTester t,
  List<GeometryItem> items, {
  Size size = const Size(390, 844),
  MasteryTracker? tracker,
}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: GeometryPracticePage(items: items, tracker: tracker),
      ),
    ),
  );
}

Future<void> _tap(WidgetTester t, String key) async {
  final f = find.byKey(Key(key));
  await t.ensureVisible(f);
  await t.tap(f);
  await t.pump();
}

String _text(WidgetTester t, String key) =>
    t.widget<Text>(find.byKey(Key(key))).data!;

bool _next(WidgetTester t) =>
    find.byKey(const Key('geometry-next')).evaluate().isNotEmpty;

void main() {
  group('数据', () {
    test('一组 5 题恰好五种玩法各一，起始都不等于目标，reverse 从直线开始', () {
      final items = _all();
      expect(items.length, 5);
      expect(items.map((i) => i.mode).toSet().length, 5);
      for (final i in items) {
        switch (i.mode) {
          case GeometryMode.free:
          case GeometryMode.claim:
            break;
          default:
            expect(
              judgeGeometry(
                i,
                leftExtended: i.initialLeft,
                rightExtended: i.initialRight,
              ).correct,
              isFalse,
              reason: '${i.id} 起始不能是答案',
            );
        }
      }
      final rev = items.firstWhere((i) => i.mode == GeometryMode.reverse);
      expect([rev.initialLeft, rev.initialRight], [true, true]);
      expect(
        claimHolds(items.firstWhere((i) => i.mode == GeometryMode.claim)),
        isFalse,
      );
    });

    test('校验：一组 5 题少于 4 种玩法、起始等于目标、reverse 不从直线开始、缺 claim 都报错', () {
      final same = [
        for (var i = 0; i < 5; i++) _item({'id': 'g$i'}),
      ];
      expect(() => parseGeometryItems(_doc(same)), throwsFormatException);
      // 只有 3 种玩法（free、target、measure）不够 4 种。
      final seg = {'targetKind': 'segment', 'rayDirection': null};
      expect(
        () => parseGeometryItems(
          _doc([
            _item({'id': 'a', 'mode': 'free'}),
            _item({'id': 'b'}),
            _item({'id': 'c'}),
            _item({'id': 'd', 'mode': 'measure', ...seg}),
            _item({'id': 'e', 'mode': 'measure', ...seg}),
          ]),
        ),
        throwsFormatException,
      );
      // 4 种玩法就够。
      expect(
        parseGeometryItems(
          _doc([
            _item({'id': 'a', 'mode': 'free'}),
            _item({'id': 'b'}),
            _item({'id': 'c'}),
            _item({'id': 'd', 'mode': 'measure', ...seg}),
            _item({
              'id': 'e',
              'mode': 'reverse',
              'start': {'left': true, 'right': true},
            }),
          ]),
        ).length,
        5,
      );
      expect(
        () => parseGeometryItems(
          _doc([
            _item({
              'mode': 'target',
              'start': {'left': true, 'right': false},
            }),
          ], group: 1),
        ),
        throwsFormatException,
        reason: '起始（左延伸）正好就是目标射线（向左）',
      );
      expect(
        () => parseGeometryItems(
          _doc([
            _item({
              'mode': 'reverse',
              'start': {'left': true, 'right': false},
            }),
          ], group: 1),
        ),
        throwsFormatException,
      );
      expect(
        () => parseGeometryItems(
          _doc([
            _item({'mode': 'claim'}),
          ], group: 1),
        ),
        throwsFormatException,
      );
      expect(
        () => parseGeometryItems(
          _doc([
            _item({'mode': 'nope'}),
          ], group: 1),
        ),
        throwsFormatException,
      );
      expect(
        () => parseGeometryItems(
          _doc([
            _item({
              'start': {'left': 1, 'right': false},
            }),
          ], group: 1),
        ),
        throwsFormatException,
      );
      expect(
        () => parseGeometryItems(
          _doc([
            _item({
              'claim': {'kind': 'line'},
            }),
          ], group: 1),
        ),
        throwsFormatException,
        reason: '只有 claim 题才能写 claim',
      );
    });

    test('尺子读数、复述、claim 判定、free 完成都是整数/布尔比较', () {
      final it = _all().firstWhere((i) => i.mode == GeometryMode.measure);
      expect(
        rulerReading(it, leftExtended: false, rightExtended: false),
        '6 厘米',
      );
      expect(rulerReading(it, leftExtended: true, rightExtended: false), '量不完');
      expect(rulerReading(it, leftExtended: true, rightExtended: true), '量不完');
      final rev = _all().firstWhere((i) => i.mode == GeometryMode.reverse);
      expect(
        reverseRecap(rev, leftExtended: true, rightExtended: false),
        '你收回了右端。',
      );
      expect(
        reverseRecap(rev, leftExtended: true, rightExtended: true),
        '你还没动过手柄。',
      );
      expect(freeComplete({LineKind.segment, LineKind.ray}), isFalse);
      expect(freeComplete(LineKind.values.toSet()), isTrue);
    });
  });

  group('逐种玩法', () {
    testWidgets('free：先试一试，三种线都摆过才能点「我发现了」', (t) async {
      await _pump(t, _all().sublist(0, 1));
      await _tap(t, 'geometry-check');
      expect(_text(t, 'geometry-feedback'), contains('射线'));
      expect(_next(t), isFalse);
      await _tap(t, 'geometry-right'); // 射线
      await _tap(t, 'geometry-left'); // 直线
      expect(_text(t, 'geometry-seen'), contains('3 / 3'));
      await _tap(t, 'geometry-check');
      expect(_next(t), isTrue);
    });

    testWidgets('target：方向错了只说哪一端再想想，改对后通过；错三次才出提示', (t) async {
      final tr = MasteryTracker();
      await _pump(t, _all().sublist(1, 2), tracker: tr);
      await _tap(t, 'geometry-left'); // 往左了，题目要往右
      for (var i = 0; i < 3; i++) {
        await _tap(t, 'geometry-check');
      }
      expect(_text(t, 'geometry-feedback'), contains('端'));
      expect(find.byKey(const Key('geometry-hint')), findsOneWidget);
      await _tap(t, 'geometry-left'); // 收回
      await _tap(t, 'geometry-right');
      await _tap(t, 'geometry-check');
      expect(_next(t), isTrue);
      expect(tr.totalAttempts, 1);
      expect(tr.totalCorrect, 0, reason: '只记第一次作答');
    });

    testWidgets('measure：没点「量一量」不算；量完读数随线变化，摆成线段才对', (t) async {
      final tr = MasteryTracker();
      await _pump(t, _all().sublist(2, 3), tracker: tr);
      expect(_text(t, 'geometry-ruler-reading'), contains('？'));
      await _tap(t, 'geometry-left');
      await _tap(t, 'geometry-right');
      await _tap(t, 'geometry-check');
      expect(_text(t, 'geometry-feedback'), contains('量一量'));
      expect(tr.totalAttempts, 0, reason: '没量过不记作答');
      await _tap(t, 'geometry-measure');
      expect(_text(t, 'geometry-ruler-reading'), contains('6 厘米'));
      await _tap(t, 'geometry-right');
      expect(_text(t, 'geometry-ruler-reading'), contains('量不完'));
      await _tap(t, 'geometry-right');
      await _tap(t, 'geometry-check');
      expect(_next(t), isTrue);
      expect(tr.totalCorrect, 1);
    });

    testWidgets('reverse：从直线开始，复述收回了哪一端，收回正确的一端才对', (t) async {
      await _pump(t, _all().sublist(3, 4));
      expect(_text(t, 'geometry-recap'), contains('没动过'));
      await _tap(t, 'geometry-left'); // 收回左端：不对（要向左延伸）
      expect(_text(t, 'geometry-recap'), contains('收回了左端'));
      await _tap(t, 'geometry-check');
      expect(_next(t), isFalse);
      await _tap(t, 'geometry-left');
      await _tap(t, 'geometry-right');
      expect(_text(t, 'geometry-recap'), contains('收回了右端'));
      await _tap(t, 'geometry-check');
      expect(_next(t), isTrue);
    });

    testWidgets('claim：判断说法；说错了再判；判「不对」后把图改成说法的样子', (t) async {
      final tr = MasteryTracker();
      await _pump(t, _all().sublist(4, 5), tracker: tr);
      expect(
        find.byKey(const Key('geometry-kind')),
        findsNothing,
        reason: '判断前不亮出名字',
      );
      // 判断阶段手柄不能动。
      await t.tap(find.byKey(const Key('geometry-handle-right')));
      await t.pump();
      expect(find.byKey(const Key('geometry-right-arrow')), findsOneWidget);
      await _tap(t, 'geometry-claim-true');
      expect(_text(t, 'geometry-feedback'), contains('一样吗'));
      expect(_next(t), isFalse);
      await _tap(t, 'geometry-claim-false');
      expect(find.byKey(const Key('geometry-check')), findsOneWidget);
      expect(_text(t, 'geometry-kind'), contains('射线'));
      await _tap(t, 'geometry-check');
      expect(_next(t), isFalse, reason: '图还没改成线段');
      await _tap(t, 'geometry-right');
      await _tap(t, 'geometry-check');
      expect(_next(t), isTrue);
      expect(tr.totalAttempts, 1);
      expect(tr.totalCorrect, 0, reason: '第一次判断错了，只记第一次');
    });

    testWidgets('claim：说法本来就对，判「说得对」直接通过', (t) async {
      final it = parseGeometryItems(
        _doc([
          _item({
            'mode': 'claim',
            'claim': {'kind': 'line'},
            'start': {'left': true, 'right': true},
          }),
        ], group: 1),
      );
      await _pump(t, it);
      await _tap(t, 'geometry-claim-true');
      expect(_next(t), isTrue);
    });
  });

  group('操作方式', () {
    testWidgets('拖手柄：向外拖延伸、向里拖收回，画面当场刷新', (t) async {
      await _pump(t, _all().sublist(1, 2));
      expect(find.byKey(const Key('geometry-right-dot')), findsOneWidget);
      await t.drag(
        find.byKey(const Key('geometry-handle-right')),
        const Offset(60, 0),
      );
      await t.pump();
      expect(find.byKey(const Key('geometry-right-arrow')), findsOneWidget);
      await t.drag(
        find.byKey(const Key('geometry-handle-right')),
        const Offset(-60, 0),
      );
      await t.pump();
      expect(find.byKey(const Key('geometry-right-dot')), findsOneWidget);
      await t.drag(
        find.byKey(const Key('geometry-handle-left')),
        const Offset(-60, 0),
      );
      await t.pump();
      expect(find.byKey(const Key('geometry-left-arrow')), findsOneWidget);
    });

    testWidgets('读屏点按：手柄有语义、点按动作能延伸/收回，尺子读数跟着变', (t) async {
      final h = t.ensureSemantics();
      await _pump(t, _all().sublist(0, 1));
      final node = t.getSemantics(
        find.byKey(const Key('geometry-handle-right')),
      );
      expect(node.label, contains('右端手柄'));
      expect(node.label, contains('端点'));
      t.semantics.tap(find.semantics.byLabel(RegExp('右端手柄')));
      await t.pump();
      expect(find.byKey(const Key('geometry-right-arrow')), findsOneWidget);
      expect(_text(t, 'geometry-ruler-reading'), contains('量不完'));
      expect(
        t.getSemantics(find.byKey(const Key('geometry-handle-right'))).label,
        contains('已延伸'),
      );
      h.dispose();
    });
  });

  for (final size in const [Size(390, 844), Size(360, 640)]) {
    testWidgets(
      '${size.width.toInt()}×${size.height.toInt()}：五题玩到结算页，底栏按钮始终在屏内且不溢出',
      (t) async {
        final tr = MasteryTracker();
        await _pump(t, _all(), size: size, tracker: tr);
        void inScreen(String key) {
          final r = t.getRect(find.byKey(Key(key)));
          expect(r.bottom, lessThanOrEqualTo(size.height), reason: '$key 被挤出屏');
          expect(r.top, greaterThan(0), reason: key);
        }

        // 1 free
        inScreen('geometry-check');
        await _tap(t, 'geometry-right');
        await _tap(t, 'geometry-left');
        await _tap(t, 'geometry-check');
        inScreen('geometry-next');
        await _tap(t, 'geometry-next');
        // 2 target：射线向右
        await _tap(t, 'geometry-right');
        await _tap(t, 'geometry-check');
        await _tap(t, 'geometry-next');
        // 3 measure
        await _tap(t, 'geometry-left');
        await _tap(t, 'geometry-right');
        await _tap(t, 'geometry-measure');
        await _tap(t, 'geometry-check');
        await _tap(t, 'geometry-next');
        // 4 reverse：收回右端
        await _tap(t, 'geometry-right');
        await _tap(t, 'geometry-check');
        await _tap(t, 'geometry-next');
        // 5 claim
        inScreen('geometry-claim-true');
        inScreen('geometry-claim-false');
        await _tap(t, 'geometry-claim-false');
        await _tap(t, 'geometry-right');
        await _tap(t, 'geometry-check');
        await _tap(t, 'geometry-next');
        expect(t.takeException(), isNull);
        expect(find.byKey(const Key('geometry-summary')), findsOneWidget);
        expect(find.textContaining('答对 5 / 5'), findsOneWidget);
      },
    );
  }

  testWidgets('golden：五种玩法各一张（390×844）', (t) async {
    final items = _all();
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    for (var i = 0; i < 5; i++) {
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(body: GeometryPracticePage(items: [items[i]])),
        ),
      );
      if (items[i].mode == GeometryMode.measure) {
        await _tap(t, 'geometry-measure');
      }
      if (items[i].mode == GeometryMode.reverse) {
        await _tap(t, 'geometry-right');
      }
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/ma197_geometry_${items[i].mode.name}.png'),
      );
    }
  });
}
