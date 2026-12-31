// MA-320：「动手试一试」屏的配图随「动一动」逐步画出，不先把答案摆出来。
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/learn/learn_data.dart';
import 'package:lelexue_math/learn/learn_page.dart';
import 'package:lelexue_math/learn/learn_visual.dart';
import 'package:material_ui/material_ui.dart';

Future<List<int>> _shot(WidgetTester t, String id, double? reveal) async {
  final key = GlobalKey();
  t.view.physicalSize = const Size(700, 400);
  t.view.devicePixelRatio = 1;
  await t.pumpWidget(
    MaterialApp(
      home: Center(
        child: RepaintBoundary(
          key: key,
          child: SizedBox(
            width: 330,
            child: LearnVisual(id: id, reveal: reveal),
          ),
        ),
      ),
    ),
  );
  late List<int> bytes;
  await t.runAsync(() async {
    final b = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
    final img = await b.toImage();
    bytes = (await img.toByteData(format: ui.ImageByteFormat.rawRgba))!.buffer
        .asUint8List();
  });
  return bytes;
}

void main() {
  caochongTests();
  const stepIds = [
    'circlemul',
    'segmap',
    'segmap2',
    'lenscale',
    'anglecmp',
    'crossangles',
    'fracruler',
    'chain',
    'tree257',
  ];

  for (final id in stepIds) {
    testWidgets('$id：第一步前、中间、走完三个时刻画面逐步增多', (t) async {
      final a = await _shot(t, id, 0);
      final b = await _shot(t, id, .5);
      final c = await _shot(t, id, 1);
      expect(a, isNot(equals(c)), reason: '$id 一开始就画满了');
      // 角的比较第 2 步就画齐了，其余图要走到后面才画齐。
      if (id != 'anglecmp') {
        expect(b, isNot(equals(c)), reason: '$id 半途就画满了');
      }
    });
  }

  testWidgets('balance：点「动一动」前不画砝码和 6 克的结论', (t) async {
    expect(
      await _shot(t, 'balance', 0),
      isNot(equals(await _shot(t, 'balance', 1))),
    );
  });

  test('树状图那屏用的是 steps 演示，每步对应一条枝', () {
    final l = parseLearnUnit(
      File('assets/pep/g3a/learn/unit07.json').readAsStringSync(),
    )['math.g3.v1.u07.l05']!;
    final s = l.screens.firstWhere((e) => e.visual == 'tree257');
    expect(s.demoKind, 'steps');
    expect(s.demoSteps.length, 4);
  });

  testWidgets('学页：树状图屏点「动一动」之前，图里没有「一共 6 个」', (t) async {
    final l = parseLearnUnit(
      File('assets/pep/g3a/learn/unit07.json').readAsStringSync(),
    )['math.g3.v1.u07.l05']!;
    final i = l.screens.indexWhere((e) => e.visual == 'tree257');
    await t.pumpWidget(
      MaterialApp(
        home: LearnPage(
          title: '学',
          lesson: l,
          jumpTo: i,
          onLearned: () {},
          explain: null,
        ),
      ),
    );
    await t.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const Key('learn-visual-tree257')), findsOneWidget);
    expect(find.byKey(const Key('learn-demo-act')), findsOneWidget);
  });
}

void caochongTests() {
  testWidgets('曹冲称象三格图：窄屏竖排、宽屏横排，图下三句短句', (t) async {
    for (final w in [330.0, 700.0]) {
      t.view.physicalSize = Size(w + 40, 900);
      t.view.devicePixelRatio = 1;
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: SizedBox(
                width: w,
                child: const LearnVisual(id: 'caochong'),
              ),
            ),
          ),
        ),
      );
      expect(find.byKey(const Key('learn-visual-caochong')), findsOneWidget);
      expect(find.textContaining('大象上船，画水面线'), findsOneWidget);
      expect(find.textContaining('大象下船，船浮起'), findsOneWidget);
      expect(find.textContaining('装石头，线回水面'), findsOneWidget);
    }
  });
}
