import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/core/readings.dart';
import 'package:lelexue_physics/templates/t3_gauge/t3_gauge.dart';
import 'package:lelexue_physics/templates/t3_gauge/t3_gauge_data.dart';
import 'package:lelexue_physics/templates/t3_gauge/t3_gauge_page.dart';
import 'package:lelexue_physics/templates/template_common.dart';
import 'package:material_ui/material_ui.dart';

// PH-IN-39：R2 量具读数台（T3，刻度尺）。
void main() {
  final src = File(
    'assets/pep/g8a/data/t3_gauge_ruler.json',
  ).readAsStringSync();
  const ruler = GaugeSpec(
    kind: 'ruler',
    min: 0,
    max: 10,
    division: 0.1,
    unit: 'cm',
  );

  test('数据解析：键齐全、场景够数，缺键与坏量程报错', () {
    final d = parseT3Data(src);
    for (final k in t3TextKeys) {
      expect(d.text(k), isNotEmpty);
    }
    expect(d.scenes.length, greaterThanOrEqualTo(10));
    expect(d.scenes.where((s) => s.tier == 0).length, 4);
    expect(d.scenes.where((s) => s.tier == 1).length, 4);
    expect(d.scenes.where((s) => s.tier == 2).length, 2);
    expect(() => parseT3Data('{"texts":{},"scenes":[]}'), throwsFormatException);
    final m = jsonDecode(src) as Map<String, dynamic>;
    final noKey = jsonDecode(src) as Map<String, dynamic>;
    (noKey['texts'] as Map).remove('solved');
    expect(() => parseT3Data(jsonEncode(noKey)), throwsFormatException);
    (m['scenes'] as List)[0]['gauge']['division'] = 0;
    expect(() => parseT3Data(jsonEncode(m)), throwsFormatException);
    (m['scenes'] as List)[0]['gauge']['division'] = 0.1;
    (m['scenes'] as List)[0]['gauge']['min'] = 10;
    expect(() => parseT3Data(jsonEncode(m)), throwsFormatException);
  });

  test('同一档连续场景不超过 3 个；超过则解析报错', () {
    final d = parseT3Data(src);
    var run = 1;
    for (var i = 1; i < d.scenes.length; i++) {
      run = d.scenes[i].tier == d.scenes[i - 1].tier ? run + 1 : 1;
      expect(run, lessThanOrEqualTo(t3MaxSameTierRun));
    }
    final m = jsonDecode(src) as Map<String, dynamic>;
    final sc = m['scenes'] as List;
    for (var i = 0; i < 4; i++) {
      sc[i]['tier'] = 0;
    }
    sc[3]['objStart'] = 0.0;
    expect(() => parseT3Data(jsonEncode(m)), throwsFormatException);
  });

  test('gaugeReading：取整格（对齐刻线），越界夹到量程内', () {
    expect(gaugeReading(ruler, 3.47), closeTo(3.5, 1e-9));
    expect(gaugeReading(ruler, 3.42), closeTo(3.4, 1e-9));
    expect(gaugeReading(ruler, -2), 0);
    expect(gaugeReading(ruler, 99), 10);
  });

  test('gaugeCorrect：容差 0.02，与旧 P1 判定对 20 个样例一致', () {
    expect(gaugeCorrect(ruler, 3.5, 3.5), isTrue);
    expect(gaugeCorrect(ruler, 3.4, 3.5), isFalse);
    for (var i = 0; i < 20; i++) {
      final truth = 2 + i * 0.37;
      final ans = truth + (i - 10) * 0.005;
      expect(
        gaugeCorrect(ruler, ans, truth),
        isCorrectRulerLength(ans, truth),
        reason: 'i=$i',
      );
    }
    const coarse = GaugeSpec(
      kind: 'ruler',
      min: 0,
      max: 10,
      division: 0.5,
      unit: 'cm',
    );
    expect(gaugeCorrect(coarse, 4.5, 4.5), isTrue);
    expect(gaugeCorrect(coarse, 5.0, 4.5), isFalse);
  });

  test('reduceByOffset：末读数减起读数', () {
    expect(reduceByOffset(8.30, 2.00), closeTo(6.30, 1e-9));
  });

  test('降档：提高档连错 2 次变标准，基础档不变', () {
    expect(tierAfterMissesGeneric(2, 1), 2);
    expect(tierAfterMissesGeneric(2, 2), 1);
    expect(tierAfterMissesGeneric(0, 5), 0);
  });

  Future<void> open(
    WidgetTester t, {
    TemplateMode mode = TemplateMode.practice,
    TemplateDone? onDone,
    String? sceneId,
  }) async {
    await t.binding.setSurfaceSize(const Size(500, 1400));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(
      MaterialApp(
        home: T3GaugePage(
          source: src,
          mode: mode,
          onDone: onDone,
          sceneId: sceneId,
        ),
      ),
    );
  }

  void setSlider(WidgetTester t, String key, double v) {
    t.widget<Slider>(find.byKey(Key(key))).onChanged!(v);
  }

  testWidgets('慢慢拖物体（每个事件只动 1px）也能拖动，不会原地不动', (t) async {
    await open(t);
    final g = await t.startGesture(t.getCenter(find.byKey(const Key('t3-ruler'))));
    for (var i = 0; i < 60; i++) {
      await g.moveBy(const Offset(1, 0));
      await t.pump();
    }
    await g.up();
    await t.pump();
    expect(find.text('物体左端在 0.0 cm 处。'), findsNothing);
  });

  testWidgets('流程：拖动→放大→读整格→答错有原因可再试→答对一次上报', (t) async {
    final results = <TemplateResult>[];
    await open(t, onDone: results.add);
    // 第一个场景 3.5：先答错。
    setSlider(t, 't3-base', 3.0);
    await t.pump();
    await t.tap(find.byKey(const Key('t3-submit')));
    await t.pump();
    expect(find.byKey(const Key('t3-tip')), findsOneWidget);
    expect(results, isEmpty);
    // 拖动物体、放大（不影响长度判定）。
    await t.drag(find.byKey(const Key('t3-ruler')), const Offset(60, 0));
    await t.pump();
    expect(find.text('物体左端在 0.0 cm 处。'), findsNothing);
    await t.tap(find.byKey(const Key('t3-zoom')));
    await t.pump();
    // 左端被拖动后，末读数 = 起点 + 3.5。
    final start = double.parse(
      RegExp(r'([\d.]+) cm').firstMatch(
        t.widget<Text>(find.byKey(const Key('t3-start'))).data!,
      )!.group(1)!,
    );
    final end = start + 3.5;
    final base = (end * 10).round() / 10;
    setSlider(t, 't3-base', base);
    await t.pump();
    await t.tap(find.byKey(const Key('t3-submit')));
    await t.pump();
    expect(find.byKey(const Key('t3-solved')), findsOneWidget);
    expect(find.byKey(const Key('t3-lesson')), findsOneWidget);
    expect(results.length, 1);
    expect(results.single.sceneId, 'ruler-b1');
    expect(results.single.misses, 1);
  });

  testWidgets('连错两次：提高档场景提示换个简单点的', (t) async {
    await open(t, sceneId: 'ruler-a1');
    for (var i = 0; i < 2; i++) {
      await t.tap(find.byKey(const Key('t3-submit')));
      await t.pump();
    }
    expect(
      t.widget<Text>(find.byKey(const Key('t3-tip'))).data,
      contains('换个简单点的'),
    );
  });

  testWidgets('只读模式：没有提交按钮，onDone 零调用', (t) async {
    var calls = 0;
    await open(
      t,
      mode: TemplateMode.readOnly,
      onDone: (_) => calls++,
    );
    expect(find.byKey(const Key('t3-submit')), findsNothing);
    expect(find.byKey(const Key('t3-explain')), findsOneWidget);
    await t.drag(find.byKey(const Key('t3-ruler')), const Offset(40, 0));
    await t.pump();
    expect(calls, 0);
  });

  testWidgets('慢慢拖（每次只动 1 像素）也能一路拖动，不会原地不动', (t) async {
    await open(t);
    String start() => t.widget<Text>(find.byKey(const Key('t3-start'))).data!;
    final before = start();
    final g = await t.startGesture(t.getCenter(find.byKey(const Key('t3-ruler'))));
    for (var i = 0; i < 60; i++) {
      await g.moveBy(const Offset(1, 0));
      await t.pump();
    }
    await g.up();
    await t.pump();
    expect(start(), isNot(before));
  });
}
