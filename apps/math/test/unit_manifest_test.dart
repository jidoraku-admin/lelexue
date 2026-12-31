// MA-30：单元清单、按单元号加载、可选题干图片。
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/unit01/items_loader.dart';
import 'package:lelexue_math/unit01/unit01_loader.dart';
import 'package:lelexue_math/units/unit_manifest.dart';
import 'package:lelexue_math/unlock/island_unlock.dart';
import 'package:material_ui/material_ui.dart';

String _one(Map<String, dynamic> stem, {String type = 'math.observe_choice'}) =>
    jsonEncode({
      'items': [
        {
          'itemType': type,
          'knowledgePoints': ['math.g3.v1.u02.k001'],
          'stem': stem,
          'options': [
            {'text': 'A'},
            {'text': 'B'},
          ],
          'answer': {'kind': 'choice', 'index': 0},
        },
      ],
    });

void main() {
  test('清单：单元号唯一，第 1 单元有数据，岛屿表与解锁表由清单生成', () {
    final nos = mathUnitManifest.map((u) => u.unitNo).toList();
    expect(nos.toSet().length, nos.length);
    expect(unitSpecFor(1)!.hasData, isTrue);
    expect(unitSpecFor(2)!.hasData, isTrue);
    expect(unitSpecFor(9), isNull);
    expect(mathIslands.map((i) => i.name), [
      '观察物体',
      '混合运算',
      '毫米、分米和千米',
      '多位数乘一位数',
      '线和角',
      '分数的初步认识',
      '复习与关联',
    ]);
    expect(unitSpecFor(4)!.hasData, isTrue);
    expect(unitSpecFor(5)!.hasData, isTrue);
    expect(unitSpecFor(6)!.hasData, isTrue);
    expect(unitSpecFor(7)!.hasData, isTrue);
    expect(unitSpecFor(3)!.hasData, isTrue);
    expect(const IslandUnlockTable().levelFor(2), 2);
  });

  test('允许题型按单元清单校验', () {
    final src = _one({'text': '题'}, type: 'math.match_viewpoint');
    expect(
      () => parseUnit01Items(src, allowedGames: {'observe_choice'}),
      throwsFormatException,
    );
    expect(
      parseUnit01Items(src, allowedGames: {'match_viewpoint'}),
      hasLength(1),
    );
  });

  test('题干图片可选：有则解析，无则为空', () {
    expect(parseUnit01Items(_one({'text': '题'})).single.imageAsset, isNull);
    expect(
      parseUnit01Items(_one({'text': '题', 'image': 'assets/images/a.png'}))
          .single
          .imageAsset,
      'assets/images/a.png',
    );
  });

  test('MA-17：第 2 岛数据与 docs/data 同源，78 题、11 个知识点，k003 10 题（含漏讲补缺 4 题），k004 9 题，k008 11 题（含 MA-74 方案选择 2 题），其余各 6 题', () {
    final asset = File('assets/pep/g3a/data/math-g3-unit02-items.json')
        .readAsStringSync();
    expect(
      asset,
      File('../../docs/data/math-g3-unit02-items.json').readAsStringSync(),
    );
    final spec = unitSpecFor(2)!;
    expect(
      parseUnit01Items(asset, allowedGames: spec.allowedGames),
      hasLength(78),
    );
    final json = jsonDecode(asset) as Map<String, dynamic>;
    final perKp = <String, int>{};
    for (final i in json['items'] as List) {
      final kp = (i['knowledgePoints'] as List).single as String;
      perKp[kp] = (perKp[kp] ?? 0) + 1;
    }
    expect(perKp.length, 11);
    expect(perKp['math.g3.v1.u02.k003'], 10);
    expect(perKp['math.g3.v1.u02.k004'], 9);
    expect(perKp['math.g3.v1.u02.k008'], 11);
    expect(
      perKp.entries
          .where((e) => !['k003', 'k004', 'k008'].any(e.key.endsWith))
          .every((e) => e.value == 6),
      isTrue,
    );
  });

  test('MA-19-3b：第 3 岛数据与 docs/data 同源，93 题、13 个知识点，k007 含估测共 12 题，k001 12 题，k008 11 题，k010 8 题，k012、k013 各 4 题，其余各 6 题', () {
    final asset = File('assets/pep/g3a/data/math-g3-unit03-items.json')
        .readAsStringSync();
    expect(
      asset,
      File('../../docs/data/math-g3-unit03-items.json').readAsStringSync(),
    );
    final spec = unitSpecFor(3)!;
    expect(
      parseUnit01Items(asset, allowedGames: spec.allowedGames),
      hasLength(93),
    );
    final json = jsonDecode(asset) as Map<String, dynamic>;
    final perKp = <String, int>{};
    for (final i in json['items'] as List) {
      final kp = (i['knowledgePoints'] as List).single as String;
      perKp[kp] = (perKp[kp] ?? 0) + 1;
    }
    expect(perKp.length, 13);
    expect(perKp['math.g3.v1.u03.k012'], 4);
    expect(perKp['math.g3.v1.u03.k013'], 4);
    expect(perKp['math.g3.v1.u03.k007'], 12);
    expect(perKp['math.g3.v1.u03.k001'], 12);
    expect(perKp['math.g3.v1.u03.k008'], 11);
    expect(perKp['math.g3.v1.u03.k010'], 8);
    expect(
      perKp.entries
          .where((e) => !['k007', 'k001', 'k008', 'k010', 'k012', 'k013'].any(e.key.endsWith))
          .every((e) => e.value == 6),
      isTrue,
    );
  });

  testWidgets('第 3 岛按清单加载题目', (tester) async {
    final source = File('assets/pep/g3a/data/math-g3-unit03-items.json')
        .readAsStringSync();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Unit01Loader(unitNo: 3, loadSource: () async => source),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('题目数据读取失败'), findsNothing);
    expect(find.textContaining('1 厘米里面有几个 1 毫米'), findsOneWidget);
  });

  test('MA-19-4b：第 4 岛数据与 docs/data 同源，90 题、13 个知识点，k003 8 题、k004 7 题（含漏讲补缺 3 题），k001、k007 各 9 题，k008 10 题，k012 8 题，k013 3 题，其余各 6 题', () {
    final asset = File('assets/pep/g3a/data/math-g3-unit04-items.json')
        .readAsStringSync();
    expect(
      jsonDecode(asset),
      jsonDecode(
        File('../../docs/data/math-g3-unit04-items.json').readAsStringSync(),
      ),
    );
    final spec = unitSpecFor(4)!;
    expect(
      parseUnit01Items(asset, allowedGames: spec.allowedGames),
      hasLength(90),
    );
    final json = jsonDecode(asset) as Map<String, dynamic>;
    final perKp = <String, int>{};
    for (final i in json['items'] as List) {
      final kp = (i['knowledgePoints'] as List).single as String;
      perKp[kp] = (perKp[kp] ?? 0) + 1;
    }
    expect(perKp.length, 13);
    expect(perKp['math.g3.v1.u04.k013'], 3);
    expect(perKp['math.g3.v1.u04.k003'], 8);
    expect(perKp['math.g3.v1.u04.k004'], 7);
    expect(perKp['math.g3.v1.u04.k001'], 9);
    expect(perKp['math.g3.v1.u04.k007'], 9);
    expect(perKp['math.g3.v1.u04.k008'], 10);
    expect(perKp['math.g3.v1.u04.k012'], 8);
    expect(
      perKp.entries
          .where((e) => !['k001', 'k003', 'k004', 'k007', 'k008', 'k012', 'k013'].any(e.key.endsWith))
          .every((e) => e.value == 6),
      isTrue,
    );
  });

  test('MA-19-5b：第 5 岛数据与 docs/data 同源，73 题、11 个知识点，k002、k005、k006 各 9 题，k009 为 10 题，k010、k011 各 3 题，其余各 6 题', () {
    final asset = File('assets/pep/g3a/data/math-g3-unit05-items.json')
        .readAsStringSync();
    expect(
      jsonDecode(asset),
      jsonDecode(
        File('../../docs/data/math-g3-unit05-items.json').readAsStringSync(),
      ),
    );
    final spec = unitSpecFor(5)!;
    expect(
      parseUnit01Items(asset, allowedGames: spec.allowedGames),
      hasLength(73),
    );
    final json = jsonDecode(asset) as Map<String, dynamic>;
    final perKp = <String, int>{};
    for (final i in json['items'] as List) {
      final kp = (i['knowledgePoints'] as List).single as String;
      perKp[kp] = (perKp[kp] ?? 0) + 1;
    }
    expect(perKp.length, 11);
    expect(perKp['math.g3.v1.u05.k010'], 3);
    expect(perKp['math.g3.v1.u05.k011'], 3);
    for (final k in ['k002', 'k005', 'k006']) {
      expect(perKp['math.g3.v1.u05.$k'], 9);
    }
    expect(perKp['math.g3.v1.u05.k009'], 10);
    expect(
      perKp.entries
          .where((e) => !['k002', 'k005', 'k006', 'k009', 'k010', 'k011'].any(e.key.endsWith))
          .every((e) => e.value == 6),
      isTrue,
    );
  });

  test('MA-19-6b：第 6 岛数据与 docs/data 同源，79 题、11 个知识点，k003 为 13 题、k007 为 10 题、k008 为 11 题（含漏讲补缺 2 题），其余各 6 题（MA-222 补 k011）', () {
    final asset = File('assets/pep/g3a/data/math-g3-unit06-items.json')
        .readAsStringSync();
    expect(
      jsonDecode(asset),
      jsonDecode(
        File('../../docs/data/math-g3-unit06-items.json').readAsStringSync(),
      ),
    );
    final spec = unitSpecFor(6)!;
    expect(
      parseUnit01Items(asset, allowedGames: spec.allowedGames),
      hasLength(79),
    );
    final json = jsonDecode(asset) as Map<String, dynamic>;
    final perKp = <String, int>{};
    for (final i in json['items'] as List) {
      final kp = (i['knowledgePoints'] as List).single as String;
      perKp[kp] = (perKp[kp] ?? 0) + 1;
    }
    expect(perKp.length, 11);
    expect(perKp['math.g3.v1.u06.k003'], 13);
    expect(perKp['math.g3.v1.u06.k008'], 11);
    expect(perKp['math.g3.v1.u06.k007'], 10);
    expect(perKp['math.g3.v1.u06.k011'], 3);
    expect(
      perKp.entries
          .where((e) => !e.key.endsWith('k003') &&
              !e.key.endsWith('k007') &&
              !e.key.endsWith('k008') &&
              !e.key.endsWith('k011'))
          .every((e) => e.value == 6),
      isTrue,
    );
  });

  test('MA-19-7b：第 7 岛数据与 docs/data 同源，97 题、15 个知识点，k010、k013 各 12 题，k011 为 7 题，其余各 6 题（MA-222 补 k014、k015）', () {
    final asset = File('assets/pep/g3a/data/math-g3-unit07-items.json')
        .readAsStringSync();
    expect(
      jsonDecode(asset),
      jsonDecode(
        File('../../docs/data/math-g3-unit07-items.json').readAsStringSync(),
      ),
    );
    final spec = unitSpecFor(7)!;
    expect(
      parseUnit01Items(asset, allowedGames: spec.allowedGames),
      hasLength(97),
    );
    final json = jsonDecode(asset) as Map<String, dynamic>;
    final perKp = <String, int>{};
    for (final i in json['items'] as List) {
      final kp = (i['knowledgePoints'] as List).single as String;
      perKp[kp] = (perKp[kp] ?? 0) + 1;
    }
    expect(perKp.length, 15);
    expect(perKp['math.g3.v1.u07.k011'], 7);
    expect(perKp['math.g3.v1.u07.k010'], 12);
    expect(perKp['math.g3.v1.u07.k013'], 12);
    expect(perKp['math.g3.v1.u07.k014'], 3);
    expect(perKp['math.g3.v1.u07.k015'], 3);
    expect(
      perKp.entries
          .where((e) => !e.key.endsWith('k010') &&
              !e.key.endsWith('k011') &&
              !e.key.endsWith('k013') &&
              !e.key.endsWith('k014') &&
              !e.key.endsWith('k015'))
          .every((e) => e.value == 6),
      isTrue,
    );
  });

  testWidgets('第 2 岛按清单加载题目', (tester) async {
    final source = File('assets/pep/g3a/data/math-g3-unit02-items.json')
        .readAsStringSync();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Unit01Loader(unitNo: 2, loadSource: () async => source),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('题目数据读取失败'), findsNothing);
    expect(find.textContaining('48 − 15 + 7'), findsOneWidget);
  });

  testWidgets('未入库数据的单元显示读取失败而非崩溃', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: Unit01Loader(unitNo: 9))),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('题目数据读取失败'), findsOneWidget);
  });
}
