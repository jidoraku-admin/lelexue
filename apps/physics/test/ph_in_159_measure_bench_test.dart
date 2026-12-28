// PH-IN-159（决定 0094）：测量小车的计时窗口放宽、提示行不让按钮跳动，附 golden。
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/p2_measure_bench.dart';
import 'package:material_ui/material_ui.dart';

String _text(String key, [Map<String, Object> args = const {}]) {
  var s = switch (key) {
    'benchStep1' => '第 1 步：把刻度标记拖到终点线',
    'benchStep2' => '第 2 步：点出发，小车到终点时按停',
    'benchStopwatch' => '秒表：{t} s',
    'benchTimeEarly' => '按早了，再来一次。',
    'benchTimeLate' => '按晚了，再来一次。',
    'benchTimeOk' => '✓ 测到 {t} s',
    'benchDistOk' => '✓ 路程 {s} m',
    'benchReading' => '读数 {x} m',
    _ => key,
  };
  args.forEach((k, v) => s = s.replaceAll('{$k}', '$v'));
  return s;
}

Future<void> _pump(WidgetTester t, List<(double, double)> got) async {
  t.view.physicalSize = const Size(390, 800);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: P2MeasureBench(
          distanceM: 1,
          timeS: 2,
          text: _text,
          onMeasured: (s, tt) => got.add((s, tt)),
        ),
      ),
    ),
  );
  t.widget<Slider>(find.byKey(const Key('p2-marker'))).onChanged!(1);
  await t.pump();
  await t.tap(find.byKey(const Key('p2-measure-dist')));
  await t.pump();
}

void main() {
  test('计时允许误差：至少 0.5 s，长时间按 25%', () {
    expect(timingTolerance(2), 0.5);
    expect(timingTolerance(10), 2.5);
  });

  testWidgets('小车 2 s：差 0.45 s 也算测准（旧窗口 0.4 s 会判早）', (t) async {
    final got = <(double, double)>[];
    await _pump(t, got);
    await t.tap(find.byKey(const Key('p2-timer-start')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 1550));
    await t.tap(find.byKey(const Key('p2-measure-time')));
    await t.pump();
    expect(got, hasLength(1));
  });

  testWidgets('按早出现提示后，开始按钮不上下跳；golden', (t) async {
    final got = <(double, double)>[];
    await _pump(t, got);
    final before = t.getTopLeft(find.byKey(const Key('p2-timer-start')));
    await t.tap(find.byKey(const Key('p2-timer-start')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 300));
    await t.tap(find.byKey(const Key('p2-measure-time')));
    await t.pump();
    expect(find.text('按早了，再来一次。'), findsOneWidget);
    expect(got, isEmpty);
    expect(t.getTopLeft(find.byKey(const Key('p2-timer-start'))), before);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/ph_in_159_measure_bench.png'),
    );
  });
}
