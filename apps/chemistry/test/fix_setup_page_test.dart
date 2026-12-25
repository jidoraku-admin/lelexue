import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/experiment_models.dart';
import 'package:lelexue_chemistry/slices/experiment/fix_setup_page.dart';
import 'package:material_ui/material_ui.dart';

SpotErrorExperiment _real() => parseExperimentSet(
  File('assets/rj/g9a/data/chemistry_unit4_experiments.json')
      .readAsStringSync(),
).spotErrors.firstWhere((e) => e.fix != null);

Widget _app(SpotErrorExperiment e, {void Function(bool)? onFinished}) =>
    MaterialApp(
      home: FixSetupPage(experiment: e, onFinished: onFinished),
    );

Future<void> _tap(WidgetTester t, String key) async {
  await t.ensureVisible(find.byKey(Key(key)));
  await t.tap(find.byKey(Key(key)));
  await t.pump();
}

Future<void> _open(
  WidgetTester t,
  SpotErrorExperiment e, {
  void Function(bool)? onFinished,
}) async {
  t.view.physicalSize = const Size(500, 1400);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(_app(e, onFinished: onFinished));
  await t.tap(find.text('我读完了'));
  await t.pump();
}

void main() {
  test('数据：每个部件恰有一种正确摆法，起始摆法有错，图层文件都存在', () {
    final f = _real().fix!;
    expect(f.parts.length, greaterThanOrEqualTo(3));
    expect(f.parts.any((p) => !p.states[p.start].correct), isTrue);
    final paths = <String>{f.base, f.successLayer};
    for (final p in f.parts) {
      expect(p.states.where((s) => s.correct).length, 1);
      for (final s in p.states) {
        paths.add(s.layer);
        if (s.effect != null) paths.add(s.effect!);
        expect(s.why.trim(), isNotEmpty);
      }
    }
    for (final path in paths) {
      expect(File('assets/rj/g9a/$path').existsSync(), isTrue, reason: path);
    }
  });

  test('数据校验：摆法数量、正确答案个数、起始全对都被拒绝', () {
    Map<String, dynamic> st(bool ok) => {
      'label': ok ? '对' : '错',
      'layer': 'a.svg',
      'correct': ok,
      'why': '理由',
    };
    Map<String, dynamic> fix(List<Map<String, dynamic>> states, {int? start}) =>
        {
          'base': 'b.svg',
          'success': {'layer': 'c.svg', 'note': '好'},
          'parts': [
            {
              'id': 'p',
              'label': '部件',
              'at': {'x': 0.5, 'y': 0.5},
              'states': states,
              if (start != null) 'start': start,
            },
          ],
        };
    expect(() => FixSetup.fromJson(fix([st(true)])), throwsFormatException);
    expect(
      () => FixSetup.fromJson(fix([st(true), st(true)])),
      throwsFormatException,
    );
    expect(
      () => FixSetup.fromJson(fix([st(true), st(false)], start: 0)),
      throwsFormatException,
    );
    expect(FixSetup.fromJson(fix([st(true), st(false)])).parts.single.start, 1);
  });

  testWidgets('没改就开始：演示每个错处的后果，改完再开始看到成功，进结算页', (t) async {
    final e = _real();
    var finished = false;
    await _open(t, e, onFinished: (_) => finished = true);
    expect(find.byKey(const Key('fix-stage')), findsOneWidget);
    await _tap(t, 'fix-start');
    expect(find.byKey(const Key('fix-problems')), findsOneWidget);
    for (final p in e.fix!.parts) {
      expect(find.textContaining(p.states[p.start].why), findsOneWidget);
    }
    expect(find.byKey(const Key('fix-success')), findsNothing);
    expect(finished, isFalse);
    for (final p in e.fix!.parts) {
      await _tap(t, 'fix-part-${p.id}');
      final right = p.states.indexWhere((s) => s.correct);
      await _tap(t, 'fix-opt-${p.id}-$right');
    }
    // 改动后要重新开始；之前的后果提示消失。
    expect(find.byKey(const Key('fix-problems')), findsNothing);
    await _tap(t, 'fix-start');
    expect(find.byKey(const Key('fix-success')), findsOneWidget);
    expect(finished, isTrue);
    await _tap(t, 'fix-finish');
    expect(find.byKey(const Key('chem-settlement')), findsOneWidget);
  });

  testWidgets('第一次就全改对：直接成功', (t) async {
    final e = _real();
    await _open(t, e);
    for (final p in e.fix!.parts) {
      await _tap(t, 'fix-part-${p.id}');
      await _tap(t, 'fix-opt-${p.id}-${p.states.indexWhere((s) => s.correct)}');
    }
    await _tap(t, 'fix-start');
    expect(find.byKey(const Key('fix-success')), findsOneWidget);
    expect(find.byKey(const Key('fix-problems')), findsNothing);
  });
}
