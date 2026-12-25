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
              'start': ?start,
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

  testWidgets('没改就开始：演示每个错处的后果；改完开始进入倒液体，倒太快溢出，慢慢倒完成', (t) async {
    final e = _real();
    var finished = false;
    await _open(t, e, onFinished: (_) => finished = true);
    expect(find.byKey(const Key('fix-stage')), findsOneWidget);
    await _tap(t, 'fix-start');
    expect(find.byKey(const Key('fix-problems')), findsOneWidget);
    for (final p in e.fix!.parts) {
      expect(find.textContaining(p.states[p.start].why), findsOneWidget);
    }
    // 后果有出现过程：刚开始还没画满，过一会儿才完整。
    await t.pump(const Duration(milliseconds: 2000));
    expect(find.byKey(const Key('fix-success')), findsNothing);
    expect(finished, isFalse);
    for (final p in e.fix!.parts) {
      await _tap(t, 'fix-part-${p.id}');
      final right = p.states.indexWhere((s) => s.correct);
      await _tap(t, 'fix-opt-${p.id}-$right');
    }
    expect(find.byKey(const Key('fix-problems')), findsNothing);
    await _tap(t, 'fix-start');
    // 进入倒液体环节，还没完成。
    expect(find.byKey(const Key('fix-pour-btn')), findsOneWidget);
    expect(finished, isFalse);
    // 一直按着不放：液面很快超过滤纸边缘，溢出。
    final g = await t.startGesture(
      t.getCenter(find.byKey(const Key('fix-pour-btn'))),
    );
    for (var i = 0; i < 100; i++) {
      await t.pump(const Duration(milliseconds: 50));
    }
    await g.up();
    await t.pump();
    expect(find.byKey(const Key('fix-overflow')), findsOneWidget);
    // 之后一小下一小下地倒，隔一会儿再倒，直到完成。
    for (var i = 0; i < 40 && !finished; i++) {
      await t.tap(find.byKey(const Key('fix-pour-btn')));
      await t.pump(const Duration(milliseconds: 900));
    }
    expect(finished, isTrue);
    expect(find.byKey(const Key('fix-success')), findsOneWidget);
    // 溢出过：完成说明用「有一部分浑」的那句，不说滤液是清的。
    expect(find.text(e.fix!.pour!.partialNote!), findsOneWidget);
    await _tap(t, 'fix-finish');
    expect(find.byKey(const Key('chem-settlement')), findsOneWidget);
  });

  testWidgets('星级说明和实际规则一致：写在页面上，总数含倒液体', (t) async {
    final e = _real();
    await _open(t, e);
    final total = e.fix!.parts.length + 1;
    final rule = t.widget<Text>(find.byKey(const Key('fix-star-rule'))).data!;
    expect(rule, contains(fixStarRule(total)));
    expect(rule, isNot(contains('不扣分')));
    expect(fixStarRule(4), contains('全对 3 星'));
  });

  testWidgets('第一次就全改对：直接进入倒液体，没有错误提示', (t) async {
    final e = _real();
    await _open(t, e);
    for (final p in e.fix!.parts) {
      await _tap(t, 'fix-part-${p.id}');
      await _tap(t, 'fix-opt-${p.id}-${p.states.indexWhere((s) => s.correct)}');
    }
    await _tap(t, 'fix-start');
    expect(find.byKey(const Key('fix-problems')), findsNothing);
    expect(find.byKey(const Key('fix-pour-btn')), findsOneWidget);
  });
}
