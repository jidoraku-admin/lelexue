import '../support/settlement_expect.dart';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/templates/t2_light/camera_studio_page.dart';
import 'package:lelexue_physics/templates/t2_light/t2_optics.dart';
import 'package:lelexue_physics/templates/template_checks.dart';
import 'package:lelexue_physics/templates/template_common.dart';
import 'package:material_ui/material_ui.dart';

// PH-IN-39：R9 摄影棚（凸透镜成像）。
void main() {
  final src = File('assets/pep/g8a/data/camera_studio.json').readAsStringSync();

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
    home: CameraStudioPage(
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

  CameraStudioPainter painterOf(WidgetTester t) =>
      t.widget<CustomPaint>(find.byKey(const Key('cam-canvas'))).painter!
          as CameraStudioPainter;

  /// 在画布上从 [fromX]（cm）按下，拖到 [toX]（cm）。
  Future<void> dragCm(WidgetTester t, double fromX, double toX) async {
    final box = find.byKey(const Key('cam-canvas'));
    final left = t.getTopLeft(box);
    final w = t.getSize(box).width;
    final start = Offset(
      left.dx + (fromX + 50) / 120 * w,
      left.dy + t.getSize(box).height / 2,
    );
    final dx = (toX - fromX) / 120 * w;
    // 触摸滑动阈值（18 px）会被吃掉，补上才能精确到位。
    await t.dragFrom(start, Offset(dx + (dx.isNegative ? -18 : 18), 0));
    await t.pump();
  }

  /// 把光屏拖到当前像距处。
  Future<void> focusScreen(WidgetTester t) async {
    // 拖动有触摸滑动阈值，逐次修正直到对焦。
    for (var i = 0; i < 5; i++) {
      final p = painterOf(t);
      final v = imageDistance(p.f, p.u);
      if ((p.screenX - v).abs() < 0.3) return;
      await dragCm(t, p.screenX, v);
    }
  }

  test('imageDistance：1/v = 1/f - 1/u', () {
    expect(imageDistance(10, 30), closeTo(15, 1e-9));
    expect(imageDistance(10, 15), closeTo(30, 1e-9));
    expect(imageDistance(10, 5), closeTo(-10, 1e-9));
    expect(imageDistance(10, 10), double.infinity);
    expect(() => imageDistance(0, 5), throwsArgumentError);
    expect(() => imageDistance(10, -1), throwsArgumentError);
  });

  test('lensImage：u=3f、1.5f、0.5f 三点性质与器件', () {
    final a = lensImage(10, 30)!;
    expect((a.real, a.inverted, a.device), (true, true, 'camera'));
    expect(a.mag, closeTo(0.5, 1e-9));
    final b = lensImage(10, 15)!;
    expect((b.real, b.inverted, b.device), (true, true, 'projector'));
    expect(b.mag, closeTo(2, 1e-9));
    final c = lensImage(10, 5)!;
    expect((c.real, c.inverted, c.device), (false, false, 'magnifier'));
    expect(c.mag, closeTo(2, 1e-9));
  });

  test('lensImage：u=f 不成像，u=2f 等大', () {
    expect(lensImage(10, 10), isNull);
    final e = lensImage(10, 20)!;
    expect(e.device, 'equal');
    expect(e.mag, closeTo(1, 1e-9));
  });

  test('lensFocused 容差边界', () {
    // f=10,u=30 → v=15
    expect(lensFocused(10, 30, 15, 0.5), isTrue);
    expect(lensFocused(10, 30, 15.4, 0.5), isTrue);
    expect(lensFocused(10, 30, 15.6, 0.5), isFalse);
    expect(lensFocused(10, 5, 10, 100), isFalse, reason: '虚像屏上不可能对焦');
    expect(lensFocused(10, 10, 10, 100), isFalse, reason: 'u=f 不成像');
  });

  test('数据解析：键齐全、三个区间都有、每关起点未对焦', () {
    final d = parseCameraStudioData(src);
    expect(d.scenes.length, greaterThanOrEqualTo(5));
    final devices = <String>{};
    for (final s in d.scenes) {
      for (final u in [s.uMin, s.uMax, s.start]) {
        devices.add(lensImage(s.f, u)!.device);
      }
      expect(
        lensFocused(s.f, s.start, s.screenStart, cameraFocusTol),
        isFalse,
        reason: s.id,
      );
    }
    expect(devices, {'camera', 'projector', 'magnifier'});
    expect(d.scenes.map((s) => s.f).toSet().length, greaterThanOrEqualTo(3));
  });

  test('数据解析：缺键、跨奇点、同焦距连续超 3 关抛 FormatException', () {
    for (final k in cameraStudioTextKeys) {
      final bad = src.replaceFirst('"$k":', '"x_$k":');
      expect(() => parseCameraStudioData(bad), throwsFormatException, reason: k);
    }
    final cross = src.replaceFirst('"uRange": [22, 40]', '"uRange": [15, 40]');
    expect(() => parseCameraStudioData(cross), throwsFormatException);
    final same = src
        .replaceAll('"f": 5,', '"f": 10,')
        .replaceAll('"f": 15,', '"f": 10,');
    expect(() => parseCameraStudioData(same), throwsFormatException);
  });

  testWidgets('拖蜡烛、拖屏→对焦成功→三开关答对→出现器件名', (t) async {
    tall(t);
    final done = <TemplateResult>[];
    await t.pumpWidget(host(sceneId: 'c1', onDone: done.add));
    expect(find.byKey(const Key('cam-unfocused')), findsOneWidget);
    expect(find.byKey(const Key('cam-inv-inverted')), findsNothing);
    final u0 = painterOf(t).u;
    await dragCm(t, -u0, -30); // 蜡烛从 -35 拖到 -30
    expect(painterOf(t).u, lessThan(u0));
    final s0 = painterOf(t).screenX;
    await focusScreen(t);
    expect(painterOf(t).screenX, isNot(s0));
    expect(find.byKey(const Key('cam-focused')), findsOneWidget);
    await tapKey(t, 'cam-inv-inverted');
    await tapKey(t, 'cam-size-small');
    await tapKey(t, 'cam-real-real');
    await tapKey(t, 'cam-check');
    expect(find.byKey(const Key('cam-solved')), findsOneWidget);
    expect(find.textContaining('照相机'), findsWidgets);
    expect(done.single.hit, isTrue);
    expect(done.single.sceneId, 'c1');
  });

  testWidgets('答错有原因、可再试；连错两次放宽对焦容差', (t) async {
    tall(t);
    await t.pumpWidget(host(sceneId: 'c1'));
    await focusScreen(t);
    await tapKey(t, 'cam-check');
    expect(find.byKey(const Key('cam-tip')), findsOneWidget);
    expect(find.textContaining('三项都选好'), findsOneWidget);
    await tapKey(t, 'cam-inv-upright');
    await tapKey(t, 'cam-size-big');
    await tapKey(t, 'cam-real-virtual');
    await tapKey(t, 'cam-check');
    expect(find.textContaining('有几项不对'), findsOneWidget);
    await tapKey(t, 'cam-check');
    expect(find.textContaining('对焦容差放宽'), findsOneWidget);
    expect(find.byKey(const Key('cam-solved')), findsNothing);
    await tapKey(t, 'cam-inv-inverted');
    await tapKey(t, 'cam-size-small');
    await tapKey(t, 'cam-real-real');
    await tapKey(t, 'cam-check');
    expect(find.byKey(const Key('cam-solved')), findsOneWidget);
  });

  testWidgets('「屏该往哪挪」给方向提示', (t) async {
    tall(t);
    await t.pumpWidget(host(sceneId: 'c1'));
    // c1：u=35 → v≈14，屏在 40，应往左。
    await tapKey(t, 'cam-hint-btn');
    expect(find.textContaining('往透镜方向'), findsOneWidget);
  });

  testWidgets('虚像关：屏上对不了焦，用眼睛看后才能答题，器件为放大镜', (t) async {
    tall(t);
    await t.pumpWidget(host(sceneId: 'm1'));
    expect(find.byKey(const Key('cam-inv-inverted')), findsNothing);
    await tapKey(t, 'cam-eye');
    expect(find.byKey(const Key('cam-focused')), findsOneWidget);
    await tapKey(t, 'cam-inv-upright');
    await tapKey(t, 'cam-size-big');
    await tapKey(t, 'cam-real-virtual');
    await tapKey(t, 'cam-check');
    expect(find.byKey(const Key('cam-solved')), findsOneWidget);
    expect(find.textContaining('放大镜'), findsWidgets);
    await tapKey(t, 'cam-next');
    expect(find.byKey(const Key('cam-finished')), findsOneWidget);
    expectSettlementShown();
    await tapKey(t, 'cam-again');
    expect(find.byKey(const Key('cam-goal')), findsOneWidget);
  });

  Future<void> reachFinished(
    WidgetTester t,
    Widget w, {
    String shown = 'cam-finished',
  }) async {
    tall(t);
    await t.pumpWidget(w);
    await tapKey(t, 'cam-eye');
    await tapKey(t, 'cam-inv-upright');
    await tapKey(t, 'cam-size-big');
    await tapKey(t, 'cam-real-virtual');
    await tapKey(t, 'cam-check');
    await tapKey(t, 'cam-next');
    expect(find.byKey(Key(shown)), findsOneWidget);
  }

  testWidgets('过关考验：结算处接 TemplateChecks，答完只上报一次', (t) async {
    final bank = File(
      'assets/pep/g8a/data/ch05-lens-concept.json',
    ).readAsStringSync();
    final mapping = File(
      'assets/pep/g8a/data/check_mapping.json',
    ).readAsStringSync();
    var passed = 0;
    await reachFinished(
      t,
      MaterialApp(
        home: CameraStudioPage(
          source: src,
          sceneId: 'm1',
          check: const CheckSpec(
            bankId: 'ch05-lens-concept',
            count: 2,
            knowledgeIds: [],
          ),
          checkSource: bank,
          checkMappingSource: mapping,
          onCheckPassed: () => passed++,
        ),
      ),
      shown: 'checks-option-0',
    );
    var guard = 0;
    while (passed == 0 && guard++ < 8) {
      await t.ensureVisible(find.byKey(const Key('checks-option-0')));
      await t.tap(find.byKey(const Key('checks-option-0')));
      await t.pump();
      await t.ensureVisible(find.byKey(const Key('checks-next')));
      await t.tap(find.byKey(const Key('checks-next')));
      await t.pump(const Duration(milliseconds: 300));
    }
    // 考验答完才进结算：考验题已收起，结算页出现。
    expect(passed, 1);
    expect(find.byKey(const Key('checks-option-0')), findsNothing);
    expect(find.byKey(const Key('cam-finished')), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('不传 check：结算页没有过关考验', (t) async {
    await reachFinished(t, host(sceneId: 'm1'));
    expect(find.byKey(const Key('checks-prompt')), findsNothing);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('readOnly：无三开关、无检查按钮，只看现象', (t) async {
    tall(t);
    await t.pumpWidget(host(sceneId: 'c1', mode: TemplateMode.readOnly));
    await focusScreen(t);
    expect(find.byKey(const Key('cam-focused')), findsOneWidget);
    expect(find.byKey(const Key('cam-inv-inverted')), findsNothing);
    expect(find.byKey(const Key('cam-check')), findsNothing);
    expect(find.byKey(const Key('cam-explain')), findsOneWidget);
    expect(find.byKey(const Key('cam-device')), findsOneWidget);
  });
}
