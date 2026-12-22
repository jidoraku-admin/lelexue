import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/templates/t2_light/light_path_page.dart';
import 'package:lelexue_physics/templates/t2_light/t2_optics.dart';
import 'package:lelexue_physics/templates/template_common.dart';
import 'package:material_ui/material_ui.dart';

// PH-IN-39：R8 光路台（平面镜成像、反射）。
void main() {
  final src = File('assets/pep/g8a/data/light_path.json').readAsStringSync();

  void tall(WidgetTester t) {
    t.view.physicalSize = const Size(800, 1800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
  }

  Widget host({
    String? sceneId,
    TemplateMode mode = TemplateMode.practice,
    TemplateDone? onDone,
  }) => MaterialApp(
    home: LightPathPage(
      source: src,
      sceneId: sceneId,
      mode: mode,
      onDone: onDone,
    ),
  );

  // 世界坐标 → 画布内偏移（与页面映射一致）。
  Offset px(WidgetTester t, double x, double y) {
    final size = t.getSize(find.byKey(const Key('light-canvas')));
    return Offset(
      (x / opticsWorldHalfW / 2 + 0.5) * size.width,
      (0.5 - y / opticsWorldHalfH / 2) * size.height,
    );
  }

  Future<void> dragTo(WidgetTester t, Offset from, Offset to) async {
    final tl = t.getTopLeft(find.byKey(const Key('light-canvas')));
    await t.dragFrom(tl + from, to - from);
    await t.pump();
  }

  LightPathPainter painter(WidgetTester t) =>
      t.widget<CustomPaint>(find.byKey(const Key('light-paint'))).painter!
          as LightPathPainter;

  Offset lamp(WidgetTester t, double deg) {
    final a = deg * math.pi / 180;
    return px(t, -reflectArm * math.sin(a), reflectArm * math.cos(a));
  }

  test('reflectAngle 恒等；refractAngle 空气→水与全反射', () {
    for (final a in [0.0, 0.3, 1.0]) {
      expect(reflectAngle(a), a);
    }
    final w = refractAngle(math.pi / 6, 1, 1.33);
    expect(w, closeTo(math.asin(0.5 / 1.33), 1e-9));
    expect(w, lessThan(math.pi / 6));
    expect(refractAngle(1.2, 1.5, 1), isNaN);
  });

  test('mirrorImage 对称：距离相等', () {
    const m = OpticElement(
      type: 'mirror',
      pos: (x: 1, y: 0),
      angleRad: math.pi / 2,
    );
    final img = mirrorImage((x: -2, y: 1.5), m);
    expect(img.x, closeTo(4, 1e-9));
    expect(img.y, closeTo(1.5, 1e-9));
    expect(
      distanceToMirror((x: -2, y: 1.5), m),
      closeTo(distanceToMirror(img, m), 1e-9),
    );
    const d = OpticElement(
      type: 'mirror',
      pos: (x: 0, y: 0),
      angleRad: math.pi / 4,
    );
    final i2 = mirrorImage((x: 1, y: 0), d);
    expect(i2.x, closeTo(0, 1e-9));
    expect(i2.y, closeTo(1, 1e-9));
  });

  test('traceRay：经镜反射角等于入射角；无镜只一条线', () {
    const mirror = OpticElement(type: 'mirror', pos: (x: 0, y: 0));
    final segs = traceRay(Ray((x: -1, y: 1), math.atan2(-1, 1)), const [
      mirror,
    ], length: 2);
    expect(segs.length, 3);
    expect(segs[0].b.x, closeTo(0, 1e-9));
    expect(segs[0].b.y, closeTo(0, 1e-9));
    expect(segs[1].b.x, closeTo(2 * math.sqrt1_2, 1e-9));
    expect(segs[1].b.y, closeTo(2 * math.sqrt1_2, 1e-9));
    expect(segs[2].virtual, isTrue);
    expect(traceRay(const Ray((x: 0, y: 1), 0), const [mirror]).length, 1);
    expect(traceRay(const Ray((x: 0, y: 1), 0), const []).length, 1);
  });

  test('rayPointDistance', () {
    const r = Ray((x: 0, y: 0), 0);
    expect(rayPointDistance(r, (x: 3, y: 2)), closeTo(2, 1e-9));
    expect(rayPointDistance(r, (x: -3, y: 0)), closeTo(3, 1e-9));
  });

  test('场景数据：每个场景可命中、起点不命中', () {
    final d = parseLightPathData(src);
    expect(d.scenes.length, 5);
    for (final s in d.scenes) {
      expect(sceneSolvable(s), isTrue, reason: s.id);
      expect(lightHit(s, s.start), isFalse, reason: s.id);
    }
  });

  test('降档放大容差', () {
    final s = parseLightPathData(src).scenes.firstWhere((s) => s.id == 'r1');
    expect(lightHit(s, (x: 50.5, y: 0)), isFalse);
    expect(lightHit(s, (x: 50.5, y: 0), lowered: true), isTrue);
  });

  test('数据缺键 / 无解 / 起点即命中 抛 FormatException', () {
    expect(
      () => parseLightPathData('{"texts":{},"scenes":[{}]}'),
      throwsFormatException,
    );
    final far = src.replaceFirst('"target": [2, -1]', '"target": [2, -9]');
    expect(() => parseLightPathData(far), throwsFormatException);
    final onStart = src.replaceFirst(
      '"start": [20, 0], "target": [45, 0]',
      '"start": [45, 0], "target": [45, 0]',
    );
    expect(() => parseLightPathData(onStart), throwsFormatException);
    final run = src.replaceAll('"kind": "reflect"', '"kind": "mirror"');
    expect(() => parseLightPathData(run), throwsFormatException);
  });

  testWidgets('平面镜：拖灯到对称位置→像落靶→onDone', (t) async {
    tall(t);
    final got = <TemplateResult>[];
    await t.pumpWidget(host(sceneId: 'm1', onDone: got.add));
    await t.pumpAndSettle();
    final before = painter(t).state;
    await dragTo(t, px(t, -3, 1), px(t, -2, -1));
    expect(painter(t).state, isNot(before));
    expect(find.byKey(const Key('light-readout')), findsOneWidget);
    expect(find.byKey(const Key('light-solved')), findsOneWidget);
    expect(got.single.hit, isTrue);
    expect(got.single.templateId, 't2');
  });

  testWidgets('平面镜：放错给提示，可再试，连错 2 次放大靶点', (t) async {
    tall(t);
    await t.pumpWidget(host(sceneId: 'm1'));
    await t.pumpAndSettle();
    await dragTo(t, px(t, -3, 1), px(t, -1, 2));
    expect(find.byKey(const Key('light-tip')), findsOneWidget);
    expect(find.byKey(const Key('light-solved')), findsNothing);
    expect(painter(t).lowered, isFalse);
    await dragTo(t, px(t, -1, 2), px(t, -4, 0));
    expect(find.textContaining('已把靶放大'), findsOneWidget);
    expect(painter(t).lowered, isTrue);
    await dragTo(t, px(t, -4, 0), px(t, -2, -1));
    expect(find.byKey(const Key('light-solved')), findsOneWidget);
  });

  testWidgets('反射：拖光源调入射角射中靶', (t) async {
    tall(t);
    final got = <TemplateResult>[];
    await t.pumpWidget(host(sceneId: 'r1', onDone: got.add));
    await t.pumpAndSettle();
    expect(painter(t).state.x, 20);
    await dragTo(t, lamp(t, 20), lamp(t, 45));
    expect(painter(t).state.x, closeTo(45, 1));
    expect(find.byKey(const Key('light-solved')), findsOneWidget);
    expect(got.single.sceneId, 'r1');
  });

  testWidgets('readOnly：无靶、不判定、不回调', (t) async {
    tall(t);
    final got = <TemplateResult>[];
    await t.pumpWidget(
      host(sceneId: 'm1', mode: TemplateMode.readOnly, onDone: got.add),
    );
    await t.pumpAndSettle();
    expect(painter(t).showTarget, isFalse);
    await dragTo(t, px(t, -3, 1), px(t, -2, -1));
    expect(find.byKey(const Key('light-solved')), findsNothing);
    expect(find.byKey(const Key('light-explain')), findsOneWidget);
    expect(got, isEmpty);
  });
}
