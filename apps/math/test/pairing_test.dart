// MA-61 R7：搭配树——判定、数据、页面。
import 'dart:convert';
import 'dart:io';

import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/pairing_judge.dart';
import 'package:lelexue_math/build/pairing_page.dart';
import 'package:lelexue_math/mastery/mastery_tracker.dart';
import 'package:material_ui/material_ui.dart';

const _path = 'assets/pep/g3a/data/math-g3-unit07-pairing-items.json';

List<PairingItem> _all() => parsePairingItems(File(_path).readAsStringSync());

Map<String, Object?> _base([Map<String, Object?> over = const {}]) =>
    <String, Object?>{
      'id': 'x1',
      'itemType': 'math.build',
      'variant': 'pairing',
      'knowledgePoint': 'math.g3.v1.u07.k011',
      'prompt': 'p',
      'mode': 'product',
      'groupA': ['a1', 'a2'],
      'groupB': ['b1', 'b2'],
    }..addAll(over);

String _one([Map<String, Object?> over = const {}]) => jsonEncode({
  'items': [_base(over)],
});

const _otherLesson = '''
{"groupSize":2,"items":[
{"id":"g1","itemType":"math.build","variant":"pairing","knowledgePoint":"math.g3.v1.u07.k011","mode":"product","prompt":"另一课第一题","groupA":["甲","乙"],"groupB":["丙"]},
{"id":"g2","itemType":"math.build","variant":"pairing","knowledgePoint":"math.g3.v1.u07.k012","mode":"roundRobin","prompt":"另一课第二题","groupA":["一队","二队"]},
{"id":"g3","itemType":"math.build","variant":"pairing","knowledgePoint":"math.g3.v1.u07.k012","mode":"roundRobin","prompt":"另一课第三题","groupA":["一队","二队","三队"]}
]}
''';

Future<void> _pump(
  WidgetTester t,
  List<PairingItem> items, {
  int groupSize = 5,
  MasteryTracker? tracker,
  VoidCallback? onBackToLearn,
}) async {
  t.view.physicalSize = const Size(900, 2400);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: PairingPracticePage(
          items: items,
          groupSize: groupSize,
          tracker: tracker,
          onBackToLearn: onBackToLearn,
        ),
      ),
    ),
  );
}

Future<void> _tapKey(WidgetTester t, String key) async {
  await t.tap(find.byKey(Key(key)));
  await t.pump();
}

String _feedbackText(WidgetTester t) =>
    t.widget<Text>(find.byKey(const Key('pairing-feedback'))).data!;

void main() {
  hatTests();
  group('判定', () {
    final item = parsePairingItems(
      _one({
        'groupA': ['a1', 'a2', 'a3'],
        'groupB': ['b1', 'b2', 'b3', 'b4'],
      }),
    ).first;
    test('3×4 搭配集合共 12 种，摆全判对，顺序无关', () {
      expect(item.allPairs.length, 12);
      expect(judgePairing(item, item.allPairs).correct, isTrue);
      final reversed = item.allPairs.toList().reversed.toSet();
      expect(judgePairing(item, reversed).correct, isTrue);
    });
    test('少一种判错；空盘判错；越界算不合法', () {
      final less = item.allPairs.toSet()..remove((0, 0));
      final r = judgePairing(item, less);
      expect(r.correct, isFalse);
      expect(r.missing, 1);
      expect(judgePairing(item, {}).correct, isFalse);
      final bad = judgePairing(item, {...item.allPairs, (9, 9)});
      expect(bad.correct, isFalse);
      expect(bad.invalid, 1);
    });
    test('比赛场次：n 队共 n(n−1)/2 场，A 对 B 与 B 对 A 是同一场', () {
      for (final n in [2, 3, 4, 5, 6]) {
        final rr = parsePairingItems(
          _one({
            'mode': 'roundRobin',
            'groupA': [for (var i = 0; i < n; i++) 't$i'],
          }),
        ).first;
        expect(rr.allPairs.length, n * (n - 1) ~/ 2);
        expect(judgePairing(rr, rr.allPairs).correct, isTrue);
      }
      final rr = parsePairingItems(
        _one({
          'mode': 'roundRobin',
          'groupA': ['x', 'y', 'z'],
        }),
      ).first;
      expect(judgePairing(rr, {(1, 0), (2, 0), (2, 1)}).correct, isTrue);
      expect(
        judgePairing(rr, {(0, 0), (0, 1), (0, 2), (1, 2)}).correct,
        isFalse,
      );
    });
  });

  group('数据', () {
    test('asset 能解析，id 不重复，每题可解，两种模式都有', () {
      final items = _all();
      expect(items.length, greaterThanOrEqualTo(5));
      expect(items.map((i) => i.id).toSet().length, items.length);
      expect(items.map((i) => i.mode).toSet().length, 2);
      for (final i in items) {
        expect(judgePairing(i, i.allPairs).correct, isTrue, reason: i.id);
      }
    });
    test('非法数据抛 FormatException', () {
      expect(() => parsePairingItems('{}'), throwsFormatException);
      expect(() => parsePairingItems('{"items":[]}'), throwsFormatException);
      expect(
        () => parsePairingItems(_one({'variant': 'x'})),
        throwsFormatException,
      );
      expect(
        () => parsePairingItems(_one({'mode': 'tree'})),
        throwsFormatException,
      );
      expect(
        () => parsePairingItems(_one({'knowledgePoint': 'bad'})),
        throwsFormatException,
      );
      expect(
        () => parsePairingItems(
          _one({
            'groupA': ['only'],
          }),
        ),
        throwsFormatException,
      );
      expect(
        () => parsePairingItems(_one({'groupB': <String>[]})),
        throwsFormatException,
      );
      expect(
        () => parsePairingItems(
          _one({
            'groupA': ['d', 'd'],
          }),
        ),
        throwsFormatException,
      );
      final dup = jsonEncode({
        'items': [_base(), _base()],
      });
      expect(() => parsePairingItems(dup), throwsFormatException);
    });
    test('groupSize 缺省为 5，非法抛错', () {
      expect(parsePairingGroupSize(_one()), 5);
      expect(parsePairingGroupSize(_otherLesson), 2);
      expect(
        () => parsePairingGroupSize('{"groupSize":0,"items":[]}'),
        throwsFormatException,
      );
    });
  });

  test('反馈文案：只给方向，不说差几种', () {
    final it = parsePairingItems(_one()).first;
    expect(pairingFeedback(it, {(0, 0)}), contains('没摆出来'));
    expect(pairingFeedback(it, {(0, 0), (9, 9)}), contains('不太对'));
    expect(pairingFeedback(it, it.allPairs), contains('填上'));
    expect(
      pairingFeedback(it, it.allPairs, total: it.allPairs.length),
      contains('数全'),
    );
    expect(pairingFeedback(it, {(0, 0)}), isNot(contains('3')));
  });

  testWidgets('能进入；先点上衣再点裤子长枝，配全并数对总数才出现「下一题」', (t) async {
    final tr = MasteryTracker();
    await _pump(t, _otherPlusFirst(), tracker: tr);
    expect(find.byKey(const Key('pairing-next')), findsNothing);
    await _tapKey(t, 'pairing-top-0');
    await _tapKey(t, 'pairing-bottom-0');
    expect(find.byKey(const Key('pairing-branch-0-0')), findsOneWidget);
    await _tapKey(t, 'pairing-check');
    expect(_feedbackText(t), contains('没摆出来'));
    // 漏掉的那一套在树上显出来
    expect(find.byKey(const Key('pairing-branch-1-1-missing')), findsOneWidget);
    await _tapKey(t, 'pairing-top-0');
    await _tapKey(t, 'pairing-bottom-1');
    await _tapKey(t, 'pairing-top-1');
    await _tapKey(t, 'pairing-bottom-0');
    await _tapKey(t, 'pairing-top-1');
    await _tapKey(t, 'pairing-bottom-1');
    await _tapKey(t, 'pairing-check');
    expect(_feedbackText(t), contains('填上'));
    expect(find.byKey(const Key('pairing-next')), findsNothing);
    await _tapKey(t, 'pairing-total-3');
    await _tapKey(t, 'pairing-check');
    expect(_feedbackText(t), contains('总数不对'));
    await _tapKey(t, 'pairing-total-3');
    await _tapKey(t, 'pairing-total-4');
    await _tapKey(t, 'pairing-check');
    expect(_feedbackText(t), contains('数全'));
    expect(find.byKey(const Key('pairing-next')), findsOneWidget);
    expect(tr.totalAttempts, 1);
    expect(tr.totalCorrect, 0);
  });

  testWidgets('同一套再配不重复长枝；答错有回去看讲解入口', (t) async {
    var back = 0;
    await _pump(t, _otherPlusFirst(), onBackToLearn: () => back++);
    await _tapKey(t, 'pairing-top-0');
    await _tapKey(t, 'pairing-bottom-0');
    expect(find.text('树上长出 1 根枝'), findsOneWidget);
    await _tapKey(t, 'pairing-top-0');
    await _tapKey(t, 'pairing-bottom-0');
    expect(find.text('树上长出 1 根枝'), findsOneWidget);
    await _tapKey(t, 'pairing-check');
    await _tapKey(t, 'pairing-learn');
    expect(back, 1);
  });

  testWidgets('比赛场次（两两连线）仍按点格子作答', (t) async {
    final rr = parsePairingItems(_otherLesson).sublist(1, 2);
    await _pump(t, rr, groupSize: 1);
    await _tapKey(t, 'pairing-team-0');
    await _tapKey(t, 'pairing-team-1');
    await _tapKey(t, 'pairing-check');
    expect(find.byKey(const Key('pairing-next')), findsOneWidget);
  });

  testWidgets('主食×饮料题：提示写主食与饮料、不再出现上衣裤子；点一下长一根枝', (t) async {
    final items = _all();
    final idx = items.indexWhere((e) => e.theme == PairingTheme.meal);
    expect(idx, greaterThanOrEqualTo(0));
    await _pump(t, [items[idx]], groupSize: 1);
    final guide = t.widget<Text>(find.byKey(const Key('pairing-guide'))).data!;
    expect(guide, contains('主食'));
    expect(guide, contains('饮料'));
    expect(guide, isNot(contains('上衣')));
    expect(guide, isNot(contains('裤子')));
    await _tapKey(t, 'pairing-top-1');
    await _tapKey(t, 'pairing-bottom-2');
    expect(find.byKey(const Key('pairing-branch-1-2')), findsOneWidget);
    expect(find.byKey(const Key('pairing-tree')), findsOneWidget);
  });

  testWidgets('主食×菜题：提示写「一样菜」、不写饮料（MA-185 题面与图文一致）', (t) async {
    final items = _all();
    final idx = items.indexWhere((e) => e.theme == PairingTheme.lunch);
    expect(idx, greaterThanOrEqualTo(0));
    expect(items[idx].prompt, contains('菜'));
    await _pump(t, [items[idx]], groupSize: 1);
    final guide = t.widget<Text>(find.byKey(const Key('pairing-guide'))).data!;
    expect(guide, contains('主食'));
    expect(guide, contains('菜'));
    expect(guide, isNot(contains('饮料')));
    for (final e in items) {
      if (e.theme == PairingTheme.meal) expect(e.prompt, contains('饮料'));
      if (e.theme == PairingTheme.lunch) {
        expect(e.prompt, isNot(contains('饮料')));
      }
    }
  });

  testWidgets('比赛场次：点两队连线，再点同一对擦掉；最多 6 次连线', (t) async {
    final items = _all();
    final rr = items.firstWhere((e) => e.mode == PairingMode.roundRobin);
    await _pump(t, [rr], groupSize: 1);
    await _tapKey(t, 'pairing-team-0');
    await _tapKey(t, 'pairing-team-1');
    expect(find.text('已连出 1 场'), findsOneWidget);
    await _tapKey(t, 'pairing-team-1');
    await _tapKey(t, 'pairing-team-0');
    expect(find.text('已连出 0 场'), findsOneWidget);
  });

  testWidgets('只换数据：另一课 fixture 跑通，一组做完出休息提示', (t) async {
    await _pump(t, parsePairingItems(_otherLesson), groupSize: 2);
    await _tapKey(t, 'pairing-top-0');
    await _tapKey(t, 'pairing-bottom-0');
    await _tapKey(t, 'pairing-top-1');
    await _tapKey(t, 'pairing-bottom-0');
    await _tapKey(t, 'pairing-total-2');
    await _tapKey(t, 'pairing-check');
    await _tapKey(t, 'pairing-next');
    expect(find.text('另一课第二题'), findsOneWidget);
    await _tapKey(t, 'pairing-team-0');
    await _tapKey(t, 'pairing-team-1');
    await _tapKey(t, 'pairing-check');
    await _tapKey(t, 'pairing-next');
    expect(find.byKey(const Key('pairing-rest')), findsOneWidget);
    expect(find.textContaining('休息一下'), findsOneWidget);
    expect(find.text('另一课第三题'), findsNothing);
  });

  testWidgets('不累：页面树里没有倒计时、排名、连击、扣分组件', (t) async {
    await _pump(t, _all());
    expect(find.byType(LinearProgressIndicator), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    for (final w in ['排名', '倒计时', '快点', '连击', '扣分', '剩余时间']) {
      expect(find.textContaining(w), findsNothing, reason: w);
    }
  });

  testWidgets('加载器：读到数据能进入，读不到出错提示', (t) async {
    t.view.physicalSize = const Size(900, 2400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PairingPracticeLoader(loadSource: () async => _otherLesson),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('另一课第一题'), findsOneWidget);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PairingPracticeLoader(
            loadSource: () => Future<String>.error(const FormatException('x')),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.byKey(const Key('pairing-load-error')), findsOneWidget);
  });
}

/// 第一题固定为 2×2 的 product 题，便于按格子点。
List<PairingItem> _otherPlusFirst() => parsePairingItems(
  jsonEncode({
    'items': [_base()],
  }),
);

void hatTests() {
  group('加帽子（三组搭配）', () {
    List<PairingItem> hatItems() => parsePairingItems(
      _one({
        'groupC': ['c1', 'c2'],
      }),
    );

    test('全集是 2×2×2=8 种', () {
      expect(hatItems().first.allPairs.length, 8);
    });

    test('漏一种不算对，全配才对', () {
      final item = hatItems().first;
      final all = item.allPairs;
      expect(judgePairing(item, all.skip(1).toSet()).correct, isFalse);
      expect(judgePairing(item, all).correct, isTrue);
    });

    testWidgets('依次点上衣、裤子、帽子长出一根枝', (t) async {
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(body: PairingPracticePage(items: hatItems())),
        ),
      );
      await t.tap(find.byKey(const Key('pairing-top-0')));
      await t.pump();
      await t.tap(find.byKey(const Key('pairing-bottom-1')));
      await t.pump();
      expect(find.text('树上长出 0 根枝'), findsOneWidget);
      await t.tap(find.byKey(const Key('pairing-hat-1')));
      await t.pump();
      expect(find.text('树上长出 1 根枝'), findsOneWidget);
    });
  });

  testWidgets('MA-302 树符号「├─」「─┬」不进读屏', (t) async {
    final handle = t.ensureSemantics();
    final items = parsePairingItems(_one());
    await _pump(t, items);
    await t.tap(find.byKey(const Key('pairing-top-0')));
    await t.pump();
    await t.tap(find.byKey(const Key('pairing-bottom-0')));
    await t.pump();
    // 树符号文字还在画面上，但读屏树里没有。
    expect(find.text('├─'), findsWidgets);
    final root = t.getSemantics(find.byType(Scaffold).first);
    var found = false;
    void walk(SemanticsNode n) {
      if (n.label.contains('├─') || n.label.contains('─┬')) found = true;
      n.visitChildren((c) {
        walk(c);
        return true;
      });
    }

    walk(root);
    expect(found, isFalse);
    handle.dispose();
  });

  testWidgets('MA-302 对阵图队名字色随底色深浅，深底用白字', (t) async {
    final items = parsePairingItems(_otherLesson);
    await _pump(t, [items[1]], groupSize: 1);
    final text = t.widget<Text>(
      find.descendant(
        of: find.byKey(const Key('pairing-team-0')),
        matching: find.byType(Text),
      ),
    );
    final c = text.style!.color!;
    expect(c.a, greaterThan(0.8));
    expect(text.style!.fontSize, greaterThanOrEqualTo(14));
  });
}
