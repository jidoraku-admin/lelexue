// 360×640：学页最后一屏的按钮不被截；展开图每题答完「下一题」在屏内、点得动。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/net_judge.dart';
import 'package:lelexue_math/build/net_page.dart';
import 'package:lelexue_math/learn/learn_data.dart';
import 'package:lelexue_math/learn/learn_page.dart';
import 'package:material_ui/material_ui.dart';

Future<void> _narrow(WidgetTester t) async {
  t.view.physicalSize = const Size(360, 640);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
}

void main() {
  testWidgets('360×640：学页最后一屏「学会啦，收进知识卡册」整个按钮在屏内', (t) async {
    await _narrow(t);
    await t.pumpWidget(
      MaterialApp(
        home: LearnPage(
          title: '学',
          lesson: LearnLesson('x', const [
            LearnScreen(type: 'scene', text: '情境'),
            LearnScreen(type: 'keypoints', text: '要点', keyPoints: ['a']),
          ]),
          onLearned: () {},
        ),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('learn-next')));
    await t.pumpAndSettle();
    final r = t.getRect(find.byKey(const Key('learn-next')));
    expect(r.left, greaterThanOrEqualTo(0));
    expect(r.right, lessThanOrEqualTo(360));
    // 文字没有被省略或挤成多行（按钮高度仍是一行按钮）
    expect(find.text('学会啦，收进知识卡册'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('360×640：展开图折不成盒答对后，「下一题」在屏内且点得动', (t) async {
    await _narrow(t);
    final items = parseNetItems(
      File('assets/pep/g3a/data/math-g3-unit01-net-items.json')
          .readAsStringSync(),
    );
    final bad = items.firstWhere((i) => !i.foldable);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(body: NetPracticePage(items: [bad, bad], groupSize: 2)),
      ),
    );
    await t.pump();
    await t.tap(find.byKey(const Key('net-fold')));
    await t.pump();
    await t.tap(find.byKey(const Key('net-cannot')));
    await t.pumpAndSettle();
    final next = find.byKey(const Key('net-next'));
    expect(next, findsOneWidget);
    final r = t.getRect(next);
    expect(r.top, greaterThanOrEqualTo(0));
    expect(r.bottom, lessThanOrEqualTo(640));
    await t.tap(next);
    await t.pumpAndSettle();
    expect(find.text('第 2 / 2 题'), findsOneWidget);
    // 题干仍固定在顶部
    expect(t.getTopLeft(find.byKey(const Key('net-prompt'))).dy, lessThan(120));
  });
}
