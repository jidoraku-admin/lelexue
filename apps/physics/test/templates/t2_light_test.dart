import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/templates/t2_light/t2_light_page.dart';
import 'package:lelexue_physics/templates/t2_light/t2_optics.dart';
import 'package:lelexue_physics/templates/template_checks.dart';
import 'package:lelexue_physics/templates/template_common.dart';
import 'package:material_ui/material_ui.dart';

import '../support/settlement_expect.dart';

// PH-IN-39：R8 光路台（平面镜成像、反射、直线传播）。
void main() {
  final src = File('assets/pep/g8a/data/t2_scenes_ch04.json')
      .readAsStringSync();

  void tall(WidgetTester t) {
    t.view.physicalSize = const Size(800, 3000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
  }

  Widget host({
    String? sceneId,
    TemplateMode mode = TemplateMode.practice,
    TemplateDone? onDone,
  }) => MaterialApp(
    home: T2LightPathPage(
      source: src,
      sceneId: sceneId,
      mode: mode,
      onDone: onDone,
    ),
  );

  Future<void> tapKey(WidgetTester t, String k) async {
    await t.ensureVisible(find.byKey(Key(k)));
    await t.tap(find.byKey(Key(k)));
    await t.pump();
  }

  LightPathPainter painterOf(WidgetTester t) =>
      t.widget<CustomPaint>(find.byKey(const Key('light-canvas'))).painter!
          as LightPathPainter;

  /// 把参数从当前值拖到 [target]（按画布宽换算；容差内即可）。
  Future<void> dragTo(WidgetTester t, double target) async {
    final s = painterOf(t).scene;
    final w = t.getSize(find.byKey(const Key('light-canvas'))).width;
    final dx = (target - painterOf(t).value) / (s.max - s.min) * w;
    await t.drag(find.byKey(const Key('light-drag')), Offset(dx, 0));
    await t.pump();
  }

  test('reflectAngle 恒等', () {
    for (final a in [0.0, 0.3, 1.2]) {
      expect(reflectAngle(a), a);
    }
  });

  test('refractAngle 空气→水与全反射', () {
    final r = refractAngle(math.pi / 6, 1.0, 1.33);
    expect(r, closeTo(math.asin(0.5 / 1.33), 1e-9));
    expect(refractAngle(1.2, 1.5, 1.0).isNaN, isTrue);
    expect(refractAngle(0, 1.0, 1.33), 0);
  });

  test('mirrorImage 对称：距离相等、连线垂直镜面', () {
    const m = OpticElement(
      type: 'mirror',
      pos: (x: 50, y: 0),
      angleRad: math.pi / 2,
    );
    final img = mirrorImage((x: 20, y: 30), m);
    expect(img.x, closeTo(80, 1e-9));
    expect(img.y, closeTo(30, 1e-9));
    // 斜镜：像再对称回去应是原物。
    const m2 = OpticElement(
      type: 'mirror',
      pos: (x: 10, y: 10),
      angleRad: math.pi / 4,
    );
    final i2 = mirrorImage((x: 30, y: 12), m2);
    final back = mirrorImage(i2, m2);
    expect(back.x, closeTo(30, 1e-9));
    expect(back.y, closeTo(12, 1e-9));
  });

  test('traceRay 经水平镜反射：入射角等于反射角', () {
    final th = 30 * math.pi / 180;
    final segs = traceRay(
      Ray((x: 0, y: 0), math.atan2(math.cos(th), math.sin(th))),
      [const OpticElement(type: 'mirror', pos: (x: 0, y: 50))],
    );
    expect(segs.length, 3);
    final hit = segs[0].b;
    expect(hit.y, closeTo(50, 1e-6));
    final out = segs[1];
    final ang = math.atan2(out.b.x - out.a.x, -(out.b.y - out.a.y));
    expect(ang, closeTo(th, 1e-6));
    expect(segs[2].virtual, isTrue);
  });

  test('traceRay 没碰到镜只返回一段', () {
    final segs = traceRay(Ray((x: 0, y: 0), 0), [
      const OpticElement(type: 'mirror', pos: (x: 0, y: 50)),
    ]);
    expect(segs.length, 1);
  });

  test('shadowHeight 相似三角形与边界', () {
    expect(shadowHeight(10, 20, 60), closeTo(40, 1e-9));
    expect(shadowHeight(10, 10, 0), 10);
    expect(() => shadowHeight(10, 0, 5), throwsArgumentError);
  });

  test('pointSegmentDistance', () {
    expect(pointSegmentDistance((x: 5, y: 3), (x: 0, y: 0), (x: 10, y: 0)), 3);
    expect(pointSegmentDistance((x: -4, y: 3), (x: 0, y: 0), (x: 10, y: 0)), 5);
  });

  test('数据解析：键齐全、每关可命中、起点未命中、同类不超 3', () {
    final d = parseT2LightData(src);
    expect(d.scenes.length, greaterThanOrEqualTo(5));
    expect(d.scenes.map((s) => s.kind).toSet(),
        {LightKind.image, LightKind.reflect});
    for (final s in d.scenes) {
      expect(lightHit(s, s.start), isFalse, reason: s.id);
      var ok = false;
      for (var i = 0; i <= 400; i++) {
        if (lightHit(s, s.min + (s.max - s.min) * i / 400)) ok = true;
      }
      expect(ok, isTrue, reason: s.id);
    }
  });

  test('数据解析：缺键抛 FormatException', () {
    for (final k in t2LightTextKeys) {
      final bad = src.replaceFirst('"$k":', '"x_$k":');
      expect(() => parseT2LightData(bad), throwsFormatException, reason: k);
    }
  });

  test('数据解析：无解场景与同类连续超 3 个抛错', () {
    final unsolvable = src.replaceFirst('"tx": 70', '"tx": 5');
    expect(() => parseT2LightData(unsolvable), throwsFormatException);
    final same = src
        .replaceAll('"kind": "reflect"', '"kind": "image"')
        .replaceAll('"kind": "straight"', '"kind": "image"');
    expect(() => parseT2LightData(same), throwsFormatException);
  });

  testWidgets('拖动平面镜前的蜡烛：像随之移动，命中后给结论并可下一关', (t) async {
    tall(t);
    final done = <TemplateResult>[];
    await t.pumpWidget(host(onDone: done.add));
    expect(find.byKey(const Key('light-check')), findsOneWidget);
    final before = painterOf(t).value;
    await dragTo(t, 30);
    expect(painterOf(t).value, isNot(before));
    await tapKey(t, 'light-check');
    expect(find.byKey(const Key('light-solved')), findsOneWidget);
    expect(find.byKey(const Key('light-lesson')), findsOneWidget);
    expect(done.single.hit, isTrue);
    expect(done.single.sceneId, 'm1');
    await tapKey(t, 'light-next');
    expect(painterOf(t).scene.id, 'm2');
  });

  testWidgets('没对准：提示偏差与原因，可再试，连错 2 次靶圈放大', (t) async {
    tall(t);
    final done = <TemplateResult>[];
    await t.pumpWidget(host(sceneId: 'm2', onDone: done.add));
    await tapKey(t, 'light-check');
    expect(find.byKey(const Key('light-tip')), findsOneWidget);
    expect(find.textContaining('像到镜的距离'), findsOneWidget);
    expect(painterOf(t).targetScale, 1);
    await tapKey(t, 'light-check');
    expect(painterOf(t).targetScale, 1.5);
    expect(find.textContaining('靶圈放大'), findsOneWidget);
    expect(done, isEmpty);
    // 仍可再试并成功。
    await dragTo(t, 16);
    await tapKey(t, 'light-check');
    expect(find.byKey(const Key('light-solved')), findsOneWidget);
    expect(done.single.misses, 2);
  });

  testWidgets('反射场景：调入射角射中靶，读数反射角等于入射角', (t) async {
    tall(t);
    await t.pumpWidget(host(sceneId: 'r1'));
    await dragTo(t, 35.5);
    final a = painterOf(t).value.toStringAsFixed(1);
    expect(find.text('入射角 $a°，反射角 $a°'), findsOneWidget);
    await tapKey(t, 'light-check');
    expect(find.byKey(const Key('light-solved')), findsOneWidget);
  });

  testWidgets('第三个平面镜场景：像到镜距离等于物到镜距离', (t) async {
    tall(t);
    await t.pumpWidget(host(sceneId: 'm3'));
    await dragTo(t, 24);
    await tapKey(t, 'light-check');
    expect(find.byKey(const Key('light-solved')), findsOneWidget);
  });

  testWidgets('只读版：无目标无判定按钮，可拖动看变化', (t) async {
    tall(t);
    final done = <TemplateResult>[];
    await t.pumpWidget(host(mode: TemplateMode.readOnly, onDone: done.add));
    expect(find.byKey(const Key('light-check')), findsNothing);
    expect(find.byKey(const Key('light-explain')), findsOneWidget);
    expect(painterOf(t).showTarget, isFalse);
    final before = painterOf(t).value;
    await dragTo(t, 40);
    expect(painterOf(t).value, isNot(before));
    expect(done, isEmpty);
  });

  testWidgets('指定场景通关后结束并可再来一组', (t) async {
    tall(t);
    await t.pumpWidget(host(sceneId: 'm1'));
    await dragTo(t, 30);
    await tapKey(t, 'light-check');
    await tapKey(t, 'light-next');
    expect(find.byKey(const Key('light-finished')), findsOneWidget);
    expectSettlementShown(); // PH-IN-83：光路台结算能看到乐乐、星级、按钮
    await tapKey(t, 'light-again');
    expect(find.byKey(const Key('light-check')), findsOneWidget);
  });

  testWidgets('过关考验：结算处接 TemplateChecks，答完只上报一次', (t) async {
    tall(t);
    final bank = File('assets/pep/g8a/data/ch04-application.json')
        .readAsStringSync();
    final mapping = File('assets/pep/g8a/data/check_mapping.json')
        .readAsStringSync();
    var passed = 0;
    await t.pumpWidget(
      MaterialApp(
        home: T2LightPathPage(
          source: src,
          sceneId: 'm1',
          check: const CheckSpec(
            bankId: 'ch04-application',
            count: 2,
            knowledgeIds: ['ch04-l2', 'ch04-l3'],
          ),
          checkSource: bank,
          checkMappingSource: mapping,
          onCheckPassed: () => passed++,
        ),
      ),
    );
    await dragTo(t, 30);
    await tapKey(t, 'light-check');
    await tapKey(t, 'light-next');
    expect(find.byKey(const Key('checks-option-0')), findsOneWidget);
    expect(find.byKey(const Key('light-finished')), findsNothing);
    var guard = 0;
    while (passed == 0 && guard++ < 8) {
      await tapKey(t, 'checks-option-0');
      await tapKey(t, 'checks-next');
      await t.pumpAndSettle();
    }
    // 考验答完才进结算：考验题已收起，结算页出现。
    expect(passed, 1);
    expect(find.byKey(const Key('checks-option-0')), findsNothing);
    expect(find.byKey(const Key('light-finished')), findsOneWidget);
  });

  testWidgets('不传 check：结算页没有过关考验', (t) async {
    tall(t);
    await t.pumpWidget(host(sceneId: 'm1'));
    await dragTo(t, 30);
    await tapKey(t, 'light-check');
    await tapKey(t, 'light-next');
    expect(find.byKey(const Key('light-finished')), findsOneWidget);
    expect(find.byKey(const Key('checks-prompt')), findsNothing);
  });
}
