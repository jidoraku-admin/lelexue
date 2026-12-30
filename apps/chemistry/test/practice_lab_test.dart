import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/practice_lab_model.dart';
import 'package:lelexue_chemistry/scoring/chemistry_scoring.dart';
import 'package:lelexue_chemistry/slices/practice_lab/air_station_page.dart';
import 'package:lelexue_chemistry/slices/practice_lab/atom_model_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/testing/lx_font_expect.dart';
import 'package:shared/widgets/widgets.dart';

AirStationSpec _air() => parseAirStation(
  File('assets/rj/g9a/data/chemistry_air_station.json').readAsStringSync(),
);
AtomModelSpec _atom() => parseAtomModel(
  File('assets/rj/g9a/data/chemistry_atom_model.json').readAsStringSync(),
);

Future<void> _pump(WidgetTester t, Widget w) async {
  t.view.physicalSize = const Size(700, 2400);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(MaterialApp(theme: LxTheme.theme(), home: w));
}

void main() {
  test('检测站：选错传感器、接错线都测不出，选对接对才有读数', () {
    final s = _air();
    final site = s.sites.first;
    expect(readStation(s, {}, ['传感器', '数据采集器', '计算机'], site).ok, isFalse);
    expect(
      readStation(s, {'s-so2'}, ['计算机', '传感器', '数据采集器'], site).ok,
      isFalse,
    );
    expect(readStation(s, {'s-temp'}, s.chainAnswer, site).ok, isFalse);
    final r = readStation(s, {'s-so2', 's-pm25'}, s.chainAnswer, site);
    expect(r.ok, isTrue);
    expect(r.lines.length, 2);
    // 读数里偏高最多的地点就是评价题的答案
    int score(StationSite x) => x.levels.values.where((v) => v == '偏高').length;
    final best = s.sites.reduce((a, b) => score(a) >= score(b) ? a : b);
    expect(best.id, s.evalAnswerSite);
  });

  test('原子模型：只有核式模型对所有现象都说得通', () {
    final s = _atom();
    final ok = [
      for (final m in s.models)
        if (s.phenomena.every((p) => p.explains[m.id]!)) m.id,
    ];
    expect(ok, [s.finalModel]);
    for (final p in s.phenomena) {
      for (final m in s.models) {
        expect(p.why[m.id], isNotEmpty);
      }
    }
  });

  testWidgets('检测站页面：先接错测不出，改对后测两处并评价通关', (t) async {
    await _pump(
      t,
      AirStationPage(
        scoring: ChemistryScoring(userId: UserId('u')),
        spec: _air(),
      ),
    );
    await t.tap(find.byKey(const Key('as-site-road')));
    await t.pump();
    expect(find.textContaining('还没选传感器'), findsOneWidget);
    await t.tap(find.byKey(const Key('as-sensor-s-so2')));
    await t.tap(find.byKey(const Key('as-slot-0-计算机')));
    await t.tap(find.byKey(const Key('as-slot-1-传感器')));
    await t.tap(find.byKey(const Key('as-slot-2-数据采集器')));
    await t.tap(find.byKey(const Key('as-site-road')));
    await t.pump();
    expect(find.textContaining('连接顺序不对'), findsOneWidget);
    await t.tap(find.byKey(const Key('as-slot-0-传感器')));
    await t.tap(find.byKey(const Key('as-slot-1-数据采集器')));
    await t.tap(find.byKey(const Key('as-slot-2-计算机')));
    await t.tap(find.byKey(const Key('as-site-road')));
    await t.pump();
    expect(find.textContaining('二氧化硫（SO₂）：一般'), findsWidgets);
    expect(find.byKey(const Key('as-eval')), findsNothing);
    // 只装二氧化硫传感器测完两处，还不能评价：缺 PM2.5。
    await t.tap(find.byKey(const Key('as-site-factory')));
    await t.pump();
    expect(find.byKey(const Key('as-missing')), findsOneWidget);
    expect(find.byKey(const Key('as-eval')), findsNothing);
    await t.tap(find.byKey(const Key('as-sensor-s-pm25')));
    await t.pump();
    // 换传感器后读数作废，要重新测。
    expect(find.byKey(const Key('as-missing')), findsNothing);
    expect(find.byKey(const Key('as-eval')), findsNothing);
    expectAllTextUsesLxFont(t, allowed: const {'MaterialIcons'});
    await t.tap(find.byKey(const Key('as-site-road')));
    await t.pump();
    await t.tap(find.byKey(const Key('as-site-factory')));
    await t.pump();
    await t.ensureVisible(find.byKey(const Key('as-eval-road')));
    await t.tap(find.byKey(const Key('as-eval-road')));
    await t.pump();
    expect(find.byKey(const Key('as-eval-msg')), findsOneWidget);
    await t.ensureVisible(find.byKey(const Key('as-eval-factory')));
    await t.tap(find.byKey(const Key('as-eval-factory')));
    await t.pump();
    expect(find.byKey(const Key('chem-settlement')), findsOneWidget);
  });

  testWidgets('原子模型页面：点现象再点模型检验，全部检验后选出核式模型', (t) async {
    final s = _atom();
    await _pump(
      t,
      AtomModelPage(
        scoring: ChemistryScoring(userId: UserId('u')),
        spec: s,
      ),
    );
    expect(find.byKey(const Key('am-final')), findsNothing);
    // 按钮、选项文字必须走打包字体，否则网页版会去请求 fonts.gstatic（大陆打不开，文字空白）。
    expectAllTextUsesLxFont(t, allowed: const {'MaterialIcons'});
    await t.tap(find.byKey(const Key('am-test-electron')));
    await t.pump();
    await t.tap(find.byKey(const Key('am-model-dalton')));
    await t.pump();
    expect(find.textContaining('✗ 说不通'), findsOneWidget);
    expect(
      find.textContaining('实心球不可再分'),
      findsOneWidget,
      reason: '理由整句显示，不被裁切',
    );
    for (final m in s.models) {
      for (final p in s.phenomena) {
        await t.ensureVisible(find.byKey(Key('am-test-${p.id}')));
        await t.tap(find.byKey(Key('am-test-${p.id}')));
        await t.pump();
        await t.ensureVisible(find.byKey(Key('am-model-${m.id}')));
        await t.tap(find.byKey(Key('am-model-${m.id}')));
        await t.pump();
      }
    }
    await t.ensureVisible(find.byKey(const Key('am-final-dalton')));
    await t.tap(find.byKey(const Key('am-final-dalton')));
    await t.pump();
    expect(find.byKey(const Key('am-final-msg')), findsOneWidget);
    await t.tap(find.byKey(const Key('am-final-rutherford')));
    await t.pump();
    expect(find.byKey(const Key('chem-settlement')), findsOneWidget);
  });

  testWidgets('原子模型页面：拖现象卡到模型上也能检验', (t) async {
    final s = _atom();
    await _pump(
      t,
      AtomModelPage(
        scoring: ChemistryScoring(userId: UserId('u')),
        spec: s,
      ),
    );
    await t.ensureVisible(find.byKey(const Key('am-drag-alpha')));
    final from = t.getCenter(find.byKey(const Key('am-drag-alpha')));
    final to = t.getCenter(find.byKey(const Key('am-model-thomson')));
    final g = await t.startGesture(from);
    await t.pump(const Duration(milliseconds: 200));
    await g.moveTo(to);
    await t.pump();
    await g.up();
    await t.pump();
    expect(find.byKey(const Key('am-result-thomson-alpha')), findsOneWidget);
  });
}
