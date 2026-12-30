import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/learn/learn_data.dart';
import 'package:lelexue_math/learn/wrong_book.dart';
import 'package:lelexue_math/unit01/items_loader.dart';
import 'package:lelexue_math/unit01/judge.dart';
import 'package:lelexue_math/unit01/unit01_page.dart';
import 'package:material_ui/material_ui.dart';

// MA-203：题号（itemId）与知识点号（kpId）分开。
const _kp = 'math.g3.v1.u01.k001';

Unit01Item _q(String sid) => Unit01Item(
  id: _kp,
  sourceId: 'math.g3.v1.u01.$sid',
  game: 'match_viewpoint',
  prompt: '题 $sid',
  answer: '对',
  distractors: const ['错'],
);

Future<void> _pump(
  WidgetTester tester,
  List<Unit01Item> items, {
  void Function(Unit01Item, bool)? onAnswered,
  bool withLearn = false,
}) => tester.pumpWidget(
  MaterialApp(
    home: Scaffold(
      body: Unit01Page(
        items: items,
        showConcepts: false,
        onItemAnswered: onAnswered,
        learnLesson: withLearn
            ? const LearnLesson('l', [LearnScreen(type: 'scene', text: 'x')])
            : null,
        onBackToLearn: withLearn ? (_) {} : null,
      ),
    ),
  ),
);

Future<void> _tapKey(WidgetTester tester, String k) async {
  await tester.tap(find.byKey(Key(k)));
  await tester.pump();
}

void main() {
  test('同一知识点的题有各自的题号，知识点号另存', () {
    final src = jsonEncode({
      'items': [
        for (final i in [1, 2])
          {
            'id': 'math.g3.v1.u01.i00$i',
            'itemType': 'math.match_viewpoint',
            'knowledgePoints': [_kp],
            'stem': {'text': '题$i'},
            'options': [
              {'text': '对'},
              {'text': '错'},
            ],
            'answer': {'kind': 'choice', 'index': 0},
          },
      ],
    });
    final items = parseUnit01Items(src);
    expect(items.map((e) => e.itemId), [
      'math.g3.v1.u01.i001',
      'math.g3.v1.u01.i002',
    ]);
    expect(items.every((e) => e.kpId == _kp), true);
  });

  test('数据没写题号时用「知识点｜题干」当稳定题号', () {
    const a = Unit01Item(
      id: _kp,
      game: 'g',
      prompt: 'p',
      answer: 'a',
      distractors: ['b'],
    );
    expect(a.itemId, '$_kp|p');
  });

  test('全部题库：每题有独立题号、知识点标签合法、同文件不重复', () {
    final dir = Directory('assets/pep/g3a/data');
    var n = 0;
    for (final f in dir.listSync().whereType<File>().where(
      (f) => f.path.endsWith('-items.json'),
    )) {
      final d = jsonDecode(f.readAsStringSync()) as Map<String, dynamic>;
      final ids = <String>{};
      for (final it in (d['items'] as List).cast<Map<String, dynamic>>()) {
        n++;
        final id = it['id'];
        expect(id, isA<String>(), reason: '${f.path} 有题没有 id');
        expect(ids.add(id as String), true, reason: '${f.path} 题号重复 $id');
        final kps = it['knowledgePoints'] ?? [it['knowledgePoint']];
        expect(kps, isNotEmpty, reason: '${f.path} $id 没有知识点');
        for (final k in (kps as List)) {
          expect(
            isValidKnowledgePointId(k as String),
            true,
            reason: '${f.path} $id 知识点 $k 不合法',
          );
          expect(id, isNot(k), reason: '${f.path} 题号与知识点号相同');
        }
      }
    }
    expect(n, greaterThan(1000));
  });

  testWidgets('①同点连续答错 2 题：队尾补做 2 道（不是 1 道）', (tester) async {
    await _pump(tester, [_q('i001'), _q('i002'), _q('i003')], withLearn: true);
    for (var i = 0; i < 2; i++) {
      await _tapKey(tester, 'option-错');
      await _tapKey(tester, 'option-对');
      await tester.tap(find.text('下一题'));
      await tester.pump();
    }
    await _tapKey(tester, 'option-对');
    await tester.tap(find.text('下一题'));
    await tester.pump();
    // 第 4、5 题是补做的 i001、i002。
    expect(find.text('题 i001'), findsOneWidget);
    await _tapKey(tester, 'option-对');
    await tester.tap(find.text('下一题'));
    await tester.pump();
    expect(find.text('题 i002'), findsOneWidget);
  });

  testWidgets('②回调给出整题：题号与知识点号分开', (tester) async {
    final got = <String>[];
    await _pump(tester, [
      _q('i001'),
      _q('i002'),
    ], onAnswered: (it, ok) => got.add('${it.itemId}/${it.kpId}/$ok'));
    await _tapKey(tester, 'option-对');
    await tester.tap(find.text('下一题'));
    await tester.pump();
    await _tapKey(tester, 'option-错');
    expect(got, [
      'math.g3.v1.u01.i001/$_kp/true',
      'math.g3.v1.u01.i002/$_kp/false',
    ]);
  });

  test('③同点答对另一题，不移走错题本里的错题', () {
    var book = recordWrongBook({}, 'L', 'i001', false, legacyKpId: _kp);
    book = recordWrongBook(book, 'L', 'i002', true, legacyKpId: _kp);
    expect(book['L'], {'i001'});
  });

  test('④错题回收取的是错的那道，不是该点前 3 题', () {
    final items = [
      for (final s in ['i001', 'i002', 'i003', 'i004']) _q(s),
    ];
    final r = recycleItems(items, {'math.g3.v1.u01.i004'}, (i) => i.itemId);
    expect(r.map((e) => e.sourceId), ['math.g3.v1.u01.i004']);
  });

  test('旧版按知识点号记的错题本仍可回收，答对该点一题后旧键移出', () {
    final items = [
      for (final s in ['i001', 'i002']) _q(s),
    ];
    final r = recycleItems(
      items,
      {_kp},
      (i) => i.itemId,
      legacyIdOf: (i) => i.kpId,
    );
    expect(r.length, 2);
    final book = recordWrongBook(
      {
        'L': {_kp},
      },
      'L',
      'i001',
      true,
      legacyKpId: _kp,
    );
    expect(book.containsKey('L'), false);
  });

  testWidgets('⑤结算「答对 N 道题」按题统计，同点只对一题只算一题', (tester) async {
    await _pump(tester, [_q('i001'), _q('i002'), _q('i003')]);
    await _tapKey(tester, 'option-对');
    await tester.tap(find.text('下一题'));
    await tester.pump();
    await _tapKey(tester, 'option-错');
    await _tapKey(tester, 'option-对');
    await tester.tap(find.text('下一题'));
    await tester.pump();
    await _tapKey(tester, 'option-对');
    await tester.tap(find.text('下一题'));
    await tester.pump();
    expect(find.text('本次答对了 3 道题'), findsOneWidget);
  });
}
