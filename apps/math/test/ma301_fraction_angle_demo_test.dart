// 修复复查：分数各课（6-3～6-6、7-2）与角的两课（5-3、5-4）的「动一动」演示与本课文字一致，
// 不再套用同一个「8 份涂 N 份」条或同一个小角图；360、1280 宽不溢出，点几次能走完一圈。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/learn/demo_frames.dart';
import 'package:lelexue_math/learn/demo_frames_data.dart';
import 'package:lelexue_math/learn/learn_data.dart';
import 'package:lelexue_math/learn/learn_page.dart';
import 'package:material_ui/material_ui.dart';

/// lessonId → 各帧说明里必须出现的关键词（来自该课文字：数、份、做法）。
const _cases = {
  'math.g3.v1.u05.l03': ['顶点', '张口', '变大', '变小'],
  'math.g3.v1.u05.l04': ['三角尺', '直角', '锐角', '钝角'],
  'math.g3.v1.u06.l03': ['1/4', '3/4', '分母相同', '1/3', '1/5'],
  'math.g3.v1.u06.l04': ['2/7', '3/7', '5/7', '分母不变'],
  'math.g3.v1.u06.l05': ['整根', '2/9', '7/9', '1 − 2/9'],
  'math.g3.v1.u06.l06': ['12', '3 份', '4 个', '1/3'],
  'math.g3.v1.u07.l02': ['平均分', '分母', '分子', '1/4'],
};

LearnLesson _lesson(String id) {
  final no = RegExp(r'u(\d\d)').firstMatch(id)!.group(1);
  return parseLearnUnit(
    File('assets/pep/g3a/learn/unit$no.json').readAsStringSync(),
  )[id]!;
}

void main() {
  for (final e in _cases.entries) {
    test('${e.key}：分帧说明包含本课关键词，图形都在画布内', () {
      final frames = demoFramesFor(e.key)!;
      expect(frames.length, greaterThanOrEqualTo(3));
      final all = frames.map((f) => f.caption).join('\n');
      for (final k in e.value) {
        expect(all, contains(k), reason: '${e.key} 缺少「$k」');
      }
      for (final f in frames) {
        for (final s in f.shapes) {
          expect(s.x, inInclusiveRange(-1, demoCanvasW), reason: e.key);
          expect(s.y, inInclusiveRange(-1, demoCanvasH), reason: e.key);
        }
      }
    });

    for (final w in [360.0, 1280.0]) {
      testWidgets('${e.key}：$w 宽点完一圈不溢出，且不是旧的 8 份条', (t) async {
        t.view.physicalSize = Size(w, 1400);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        final l = _lesson(e.key);
        final i = l.screens.indexWhere(
          (s) => s.type == 'demo' && s.demoKind != 'steps',
        );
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
        await t.pump();
        expect(find.byKey(const Key('fraction-demo-bar')), findsNothing);
        expect(find.byKey(const Key('angle-demo-canvas')), findsNothing);
        final n = demoFramesFor(e.key)!.length;
        for (var k = 0; k < n; k++) {
          await t.tap(find.byKey(const Key('learn-demo-act')));
          await t.pump();
          expect(find.byKey(const Key('frames-demo')), findsOneWidget);
          expect(t.takeException(), isNull);
        }
      });
    }
  }
}
