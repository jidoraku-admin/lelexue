// PH-IN-154：实验解谜、斜面测速台、调音台打到结算页，并经 PhysicsSettleScope 上报恰好一次。
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/ch01_lab_puzzle.dart';
import 'package:lelexue_physics/core/settle_scope.dart';
import 'package:lelexue_physics/p2_slope_lab_page.dart';
import 'package:lelexue_physics/physics_settlement.dart';
import 'package:lelexue_physics/pitch_studio/pitch_studio_page.dart';
import 'package:lelexue_physics/pitch_studio/tone_synth.dart';
import 'package:material_ui/material_ui.dart';

import 'support/p2_measure.dart';

final _texts = {
  'title': '斜面测速台',
  'intro': 'intro',
  'step1': '第一步',
  'step2': '第二步',
  'movePlate': 'moved',
  'toCalc': '去算速度',
  'dataTable': 's1={s1} t1={t1} s2={s2} t2={t2}',
  'ask1': '问1',
  'ask2': '问2',
  'ask3': '问3 s3={s3} t3={t3}',
  'answerHint': 'hint',
  'feedbackCorrect': '回答正确',
  'feedbackWrongValue': '再算一下',
  'feedbackWrongUnit': 'unit',
  'feedbackMissingUnit': 'miss',
  'feedbackUnparsable': 'bad',
  'next': '下一问',
  'confirm': '确认',
  'summary': '答对 {correct} / {total}',
  'afterAll': 'after',
  'learn': 'learn',
  'benchStart': '起点',
  'benchFinish': '金属片',
  'benchStep1': 'b1',
  'benchReading': '读数 {x}',
  'benchDistOk': 'ok {s}',
  'benchDistShort': '短了 {x}',
  'benchDistLong': '长了 {x}',
  'benchStep2': 'b2',
  'benchStopwatch': '{t}',
  'benchStartBtn': '开始',
  'measureDistBtn': '记下路程',
  'measureTimeBtn': '停止',
  'measureDist': 's={v}',
  'measureTime': 't={v}',
  'benchTimeOk': '✓ {t}',
  'benchTimeEarly': 'early',
  'benchTimeLate': 'late',
};

class _Sink implements ToneSink {
  @override
  Future<void> play(Uint8List wav) async {}
  @override
  void dispose() {}
}

Future<List<int>> _mount(WidgetTester t, Widget page) async {
  await t.binding.setSurfaceSize(const Size(390, 1800));
  addTearDown(() => t.binding.setSurfaceSize(null));
  final calls = <int>[];
  await t.pumpWidget(
    MaterialApp(
      home: PhysicsSettleScope(
        onSettled: (r) => calls.add(r.length),
        child: page,
      ),
    ),
  );
  await t.pump();
  expect(calls, isEmpty);
  return calls;
}

void _expectReportedOnce(List<int> calls) {
  expect(find.byType(PhysicsSettlement), findsOneWidget);
  expect(calls, hasLength(1), reason: '到结算页后应上报恰好一次');
  expect(calls.single, greaterThan(0));
}

void main() {
  testWidgets('第一章实验解谜：命中后上报', (t) async {
    final src = File('assets/pep/g8a/data/ch01_lab_puzzle.json')
        .readAsStringSync();
    final calls = await _mount(t, Ch01LabPuzzlePage(source: src, onSolved: () {}));
    t.widget<Slider>(find.byKey(const Key('puzzle-slope'))).onChanged!(1);
    await t.pump();
    t.widget<Slider>(find.byKey(const Key('puzzle-start'))).onChanged!(1);
    await t.pump();
    await t.tap(find.byKey(const Key('puzzle-run')));
    await t.pump();
    _expectReportedOnce(calls);
  });

  testWidgets('第一章实验解谜：先没中后命中，结算不写「还没过」（PH-IN-159）', (t) async {
    final src = File('assets/pep/g8a/data/ch01_lab_puzzle.json')
        .readAsStringSync();
    final calls = await _mount(t, Ch01LabPuzzlePage(source: src, onSolved: () {}));
    // 默认坡度 0、起点 0 不在目标区间：先跑一次没中。
    await t.tap(find.byKey(const Key('puzzle-run')));
    await t.pump();
    expect(find.byType(PhysicsSettlement), findsNothing);
    t.widget<Slider>(find.byKey(const Key('puzzle-slope'))).onChanged!(1);
    await t.pump();
    t.widget<Slider>(find.byKey(const Key('puzzle-start'))).onChanged!(1);
    await t.pump();
    await t.tap(find.byKey(const Key('puzzle-run')));
    await t.pump();
    _expectReportedOnce(calls);
    expect(find.textContaining('还没过'), findsNothing);
    expect(find.textContaining('命中目标'), findsOneWidget);
  });

  testWidgets('斜面测速台：算完三问后上报', (t) async {
    final calls = await _mount(t, P2SlopeLabPage(texts: _texts));
    await measureP2(t);
    await measureP2(t);
    await t.tap(find.text('去算速度'));
    await t.pump();
    for (final a in ['0.3 m/s', '0.214 m/s', '0.5 m/s']) {
      await t.enterText(find.byKey(const Key('slope-answer')), a);
      await t.tap(find.text('确认'));
      await t.pump();
      await t.tap(find.text('下一问'));
      await t.pump();
    }
    expect(find.byKey(const Key('slope-settlement')), findsOneWidget);
    _expectReportedOnce(calls);
  });

  testWidgets('调音台：走完四关后上报', (t) async {
    final d = PitchStudioData.parse(
      File('assets/pep/g8a/data/pitchstudio-ch02.json').readAsStringSync(),
    );
    final calls = await _mount(t, PitchStudioPage(data: d, sink: _Sink()));
    await t.drag(find.byKey(const Key('studio-slider')), const Offset(600, 0));
    await t.pump();
    await t.tap(find.byKey(const Key('studio-listen')));
    await t.pump();
    await t.tap(find.byKey(const Key('studio-check')));
    await t.pump();
    await t.tap(find.byKey(const Key('studio-next')));
    await t.pump();
    for (final r in d.levels[1].rounds) {
      final higher = (r['b'] as num) > (r['a'] as num);
      await t.tap(find.byKey(Key('studio-ans-${higher ? 'higher' : 'lower'}')));
      await t.pump();
      await t.tap(find.byKey(const Key('studio-next')));
      await t.pump();
    }
    for (final r in d.levels[2].rounds) {
      final firstLouder = (r['a'] as num) > (r['b'] as num);
      await t.tap(find.byKey(Key('studio-ans-${firstLouder ? 'first' : 'second'}')));
      await t.pump();
      await t.tap(find.byKey(const Key('studio-next')));
      await t.pump();
    }
    for (final r in d.levels[3].rounds) {
      await t.tap(find.byKey(Key('studio-ans-${r['target']}')));
      await t.pump();
      await t.tap(find.byKey(const Key('studio-next')));
      await t.pump();
    }
    expect(find.byKey(const Key('studio-settlement')), findsOneWidget);
    _expectReportedOnce(calls);
  });
}
