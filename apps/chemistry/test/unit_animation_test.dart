import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/chemistry_catalog.dart';
import 'package:lelexue_chemistry/slices/unit_animation/unit_animation.dart';
import 'package:material_ui/material_ui.dart';

// C-IN-21：动画脚本来自数据文件（assets/rj/g9a/data/animations），代码不写死台词。
void main() {
  UnitAnimationSpec spec(int unit) => chemistryCatalog.animations[unit]!;

  test('目录列出第 2–7 单元的动画，分镜 7 个，字幕不超 30 字', () {
    expect(chemistryCatalog.animations.keys.toList()..sort(), [
      2,
      3,
      4,
      5,
      6,
      7,
    ]);
    for (final n in [2, 3, 4, 5, 6, 7]) {
      final s = spec(n);
      expect(s.scenes.length, 7, reason: 'u$n');
      expect(s.key.value, 'chemistry.rj.g9a.u${n}_01');
      expect(chemistryCatalog.animationByKey('u${n}_01'), same(s));
      for (final c in s.scenes) {
        expect(c.caption.length <= 30, isTrue, reason: c.caption);
        expect(c.seconds >= 2 && c.seconds >= c.caption.length / 4, isTrue);
      }
    }
  });

  test('各单元总秒数与安全提示条设置与原脚本一致', () {
    expect(
      {
        for (final n in [2, 3, 4, 5, 6, 7]) n: spec(n).totalSeconds,
      },
      {2: 52, 3: 52, 4: 54, 5: 52, 6: 54, 7: 54},
    );
    expect(spec(3).safetyStates, {'S3'});
    expect(spec(4).safetyStates, {'S4'});
    expect(spec(5).safetyStates, {'S2'});
    for (final n in [2, 6, 7]) {
      expect(spec(n).safetyStates.length, 7, reason: 'u$n 提示条常驻');
    }
  });

  test('假版本数据：只换数据就能换动画，不改代码', () {
    const fakeAnim =
        '{"animKey":"u9_01","title":"假动画","safetyStates":["S0"],'
        '"safetyText":"假提示","scenes":[{"state":"S0","seconds":5,"caption":"假台词"}]}';
    final c = parseChemistryCatalog(
      '{"idPrefix":"x.","dropPoint":"u01.k001","lessons":[],'
      '"animations":{"9":"fake/u9_01.json"}}',
      animationSources: {'fake/u9_01.json': fakeAnim},
    );
    expect(c.animations[9]!.title, '假动画');
    expect(c.animationByKey('u9_01')!.scenes.single.caption, '假台词');
    expect(c.animationByKey('u2_01'), isNull);
  });

  testWidgets('舞台区有静态图，最后一步出现完成按钮并回调', (tester) async {
    var done = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: UnitAnimation(spec: spec(2), onFinished: () => done++),
          ),
        ),
      ),
    );
    expect(find.byKey(const Key('unit-anim-stage')), findsOneWidget);
    expect(find.byKey(const Key('unit-anim-done')), findsNothing);
    for (var i = 0; i < 6; i++) {
      await tester.tap(find.byKey(const Key('unit-anim-next')));
      await tester.pump();
    }
    await tester.tap(find.byKey(const Key('unit-anim-done')));
    expect(done, 1);
  });

  testWidgets('C-IN-81：窄屏（320 宽）最后一步「完成」不超出右边', (tester) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(child: UnitAnimation(spec: spec(2))),
        ),
      ),
    );
    for (var i = 0; i < 6; i++) {
      await tester.tap(find.byKey(const Key('unit-anim-next')));
      await tester.pump();
    }
    final r = tester.getRect(find.byKey(const Key('unit-anim-done')));
    expect(r.right, lessThanOrEqualTo(320));
    expect(r.left, greaterThanOrEqualTo(0));
    expect(tester.takeException(), isNull);
  });

  test('脚本缺失或格式不对时抛出 FormatException', () {
    expect(
      () => parseChemistryCatalog(
        '{"idPrefix":"x.","dropPoint":"d","lessons":[],"animations":{"9":"a.json"}}',
      ),
      throwsFormatException,
    );
    expect(
      () => parseUnitAnimationSpec('{"animKey":"a"}'),
      throwsFormatException,
    );
  });

  testWidgets('逐步播放、安全条常驻、可跳过与重看', (tester) async {
    var finished = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: UnitAnimation(spec: spec(2), onFinished: () => finished = true),
        ),
      ),
    );
    expect(find.byKey(const Key('unit-anim-safety')), findsOneWidget);
    await tester.tap(find.byKey(const Key('unit-anim-next')));
    await tester.pump();
    expect(find.textContaining('带火星的木条'), findsOneWidget);
    await tester.tap(find.byKey(const Key('unit-anim-skip')));
    await tester.pump();
    expect(finished, isTrue);
    expect(find.textContaining('动手做一做'), findsOneWidget);
    await tester.tap(find.byKey(const Key('unit-anim-replay')));
    await tester.pump();
    expect(find.textContaining('氧气有什么性质'), findsOneWidget);
  });
}
