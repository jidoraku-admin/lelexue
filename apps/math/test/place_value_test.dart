// S-64-a R1：数位竖式「十换一」练习页（README F.3–F.5）。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/place_value_judge.dart';
import 'package:lelexue_math/build/place_value_page.dart';
import 'package:lelexue_math/mastery/mastery_tracker.dart';
import 'package:material_ui/material_ui.dart';

// 另一课的数据（52×4，十位满二十要换两次），用同一份代码跑通。
const _otherLesson = '''
{"groupSize":2,"items":[
{"id":"fx1","itemType":"math.build","variant":"place_value","knowledgePoint":"math.g3.v1.u04.k003",
 "prompt":"每排 52 人，4 排多少人？","multiplicand":52,"multiplier":4,
 "blocksPerPlace":[2,5],"carryPlaces":[1],"target":[8,0,2]},
{"id":"fx2","itemType":"math.build","variant":"place_value","knowledgePoint":"math.g3.v1.u04.k006",
 "prompt":"0 乘 7","multiplicand":0,"multiplier":7,"blocksPerPlace":[0],"carryPlaces":[],"target":[0]}
]}
''';

Future<void> _pump(WidgetTester t, Widget page) async {
  t.view.physicalSize = const Size(1000, 2400);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(MaterialApp(home: Scaffold(body: page)));
}

Future<void> _tap(WidgetTester t, String key, [int times = 1]) async {
  for (var i = 0; i < times; i++) {
    await t.ensureVisible(find.byKey(Key(key)));
    await t.tap(find.byKey(Key(key)));
    await t.pump();
  }
}

void main() {
  late List<PlaceValueItem> items;
  setUpAll(() {
    items = parsePlaceValueItems(
      File('assets/pep/g3a/data/math-g3-unit04-place-value-items.json').readAsStringSync(),
    );
  });

  test('反馈文案：只说方向，不泄露积的数值', () {
    final it = items.first; // 6×3
    final full = placeValueFeedback(it, {0: 18, 1: 0}, {0: 3}, []);
    expect(full, contains('能换吗'));
    final few = placeValueFeedback(it, {0: 6, 1: 0}, {0: 1}, []);
    expect(few, contains('再试试'));
    for (final s in [full, few]) {
      expect(s.contains('18'), isFalse);
      expect(s.contains('8'), isFalse);
    }
  });

  test('配置：被乘数为 0 的位没有可拖的组块', () {
    final it = items.firstWhere((i) => i.multiplicand == 30);
    final c = placeValueConfigFor(it);
    expect(c.places, 3);
    expect(c.groupPlaces, [1]);
  });

  testWidgets('6×3：摆 3 组、不合成检查只出提示；合成后出现下一题，记一次作答', (t) async {
    final tracker = MasteryTracker();
    await _pump(t, PlaceValuePracticePage(items: items, tracker: tracker));
    expect(find.byKey(const Key('place-value-prompt')), findsOneWidget);
    await _tap(t, 'pv-group-0', 3);
    expect(find.text('18 块'), findsOneWidget);
    await _tap(t, 'pv-check');
    expect(find.text('这一位够十个了，能换吗？'), findsOneWidget);
    expect(find.byKey(const Key('place-value-next')), findsNothing);
    await _tap(t, 'pv-ten-0');
    expect(find.text('8 块'), findsOneWidget);
    expect(find.text('1 块'), findsOneWidget);
    await _tap(t, 'pv-check');
    expect(find.byKey(const Key('place-value-next')), findsOneWidget);
    expect(tracker.totalAttempts, 1);
    expect(tracker.totalCorrect, 0);
  });

  testWidgets('拖动也能摆组块、把十块拖进合成区', (t) async {
    await _pump(t, PlaceValuePracticePage(items: [items.first]));
    for (var i = 0; i < 2; i++) {
      final from = t.getCenter(find.byKey(const Key('pv-group-0')));
      final to = t.getCenter(find.byKey(const Key('pv-count-0')));
      await t.dragFrom(from, to - from);
      await t.pumpAndSettle();
    }
    expect(find.text('12 块'), findsOneWidget);
    final from = t.getCenter(find.byKey(const Key('pv-ten-0')));
    final zone = t.getCenter(find.byKey(const Key('pv-merge-zone')));
    await t.dragFrom(from, Offset(0, zone.dy - from.dy));
    await t.pumpAndSettle();
    expect(find.text('2 块'), findsOneWidget);
  });

  testWidgets('一组做完出休息提示；页面没有倒计时和排名', (t) async {
    await _pump(
      t,
      PlaceValuePracticePage(
        items: parsePlaceValueItems(_otherLesson),
        groupSize: parsePlaceValueGroupSize(_otherLesson),
      ),
    );
    expect(find.byType(LinearProgressIndicator), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.textContaining('排名'), findsNothing);
    expect(find.textContaining('秒'), findsNothing);
    // 52×4：个位 8；十位 20 块换两次；百位 2。
    await _tap(t, 'pv-group-0', 4);
    await _tap(t, 'pv-group-1', 4);
    await _tap(t, 'pv-ten-1', 2);
    await _tap(t, 'pv-check');
    await _tap(t, 'place-value-next');
    // 0×7：一块也不用摆，直接检查。
    await _tap(t, 'pv-check');
    await _tap(t, 'place-value-next');
    expect(find.byKey(const Key('place-value-rest')), findsOneWidget);
    expect(find.textContaining('休息'), findsOneWidget);
  });

  testWidgets('MA-302 360×640：合成区与「拿十块去换」同屏，真拖能合成；文案与可拖对象一致', (t) async {
    t.view.physicalSize = const Size(360, 640);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(body: PlaceValuePracticePage(items: [items.first])),
      ),
    );
    for (var i = 0; i < 3; i++) {
      await t.ensureVisible(find.byKey(const Key('pv-group-0')));
      await t.tap(find.byKey(const Key('pv-group-0')));
      await t.pump();
    }
    await t.ensureVisible(find.byKey(const Key('pv-ten-0')));
    await t.pumpAndSettle();
    final zone = t.getRect(find.byKey(const Key('pv-merge-zone')));
    final chip = t.getRect(find.byKey(const Key('pv-ten-0')));
    expect(zone.bottom, lessThanOrEqualTo(640 - 60), reason: '合成区在底栏之上');
    expect(chip.bottom, lessThanOrEqualTo(640 - 60), reason: '拿十块去换在底栏之上');
    expect(chip.top, greaterThan(zone.bottom), reason: '合成区在上，往上拖');
    expect(find.textContaining('拿十块去换'), findsWidgets);
    expect(find.textContaining('往下拖'), findsNothing);
    final from = chip.center;
    await t.dragFrom(from, t.getCenter(find.byKey(const Key('pv-merge-zone'))) - from);
    await t.pumpAndSettle();
    expect(find.text('8 块'), findsOneWidget);
  });
}
