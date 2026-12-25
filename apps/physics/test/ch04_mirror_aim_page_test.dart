import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared/widgets/widgets.dart';
import 'package:lelexue_physics/audio/sfx_cues.dart';
import 'package:lelexue_physics/ch04_mirror_aim_logic.dart';
import 'package:lelexue_physics/ch04_mirror_aim_page.dart';

class _Rec implements SfxPlayer {
  final cues = <SfxCue>[];
  @override
  void play(SfxCue c) => cues.add(c);
}

void main() {
  testWidgets('转镜子→发射→过关', (t) async {
    final rec = _Rec();
    await t.pumpWidget(MaterialApp(home: Ch04MirrorAimPage(sfx: rec)));
    expect(find.byKey(const Key('aim-guide-rotate')), findsOneWidget);
    await t.tap(find.byKey(const Key('aim-fire')));
    await t.pump();
    expect(find.byKey(const Key('aim-miss')), findsOneWidget);
    await t.tap(find.byKey(const Key('aim-mirror-0')));
    await t.pump();
    await t.tap(find.byKey(const Key('aim-fire')));
    await t.pump();
    expect(find.byKey(const Key('aim-angles-0')), findsOneWidget);
    expect(find.byKey(const Key('aim-next')), findsOneWidget);
    expect(find.byKey(const Key('aim-guide-rotate')), findsNothing);
    expect(rec.cues, [SfxCue.wrong, SfxCue.correct]);
  });
  testWidgets('点舞台上的镜子也能转，过关页有光路图', (t) async {
    await t.pumpWidget(MaterialApp(home: Ch04MirrorAimPage(sfx: _Rec())));
    final canvas = t.getCenter(find.byKey(const Key('aim-canvas')));
    await t.tapAt(canvas);
    await t.pump();
    expect(find.text('转镜子1（现在 45°）'), findsOneWidget);
    await t.tap(find.byKey(const Key('aim-fire')));
    await t.pump();
    t.widget<LxButton>(find.byKey(const Key('aim-next'))).onPressed!();
    await t.pump();
    final rule = t.widget<Text>(
      find.byKey(const Key('aim-rule'), skipOffstage: false),
    );
    expect(rule.data, contains('第 2/3 关'));
  });
  testWidgets('第 3 关点舞台上的镜子 2 也能转', (t) async {
    t.view.physicalSize = const Size(900, 1800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        home: Ch04MirrorAimPage(sfx: _Rec(), levels: [aimLevels[2]]),
      ),
    );
    final box = t.getTopLeft(find.byKey(const Key('aim-canvas')));
    final size = t.getSize(find.byKey(const Key('aim-canvas')));
    final u = size.height / 3 < size.width / 4
        ? size.height / 3
        : size.width / 4;
    final o = box + Offset((size.width - 4 * u) / 2, 0);
    await t.tapAt(o + Offset(2.4 * u, 0.8 * u));
    await t.pump();
    expect(find.text('转镜子2（现在 45°）'), findsOneWidget);
    expect(find.text('转镜子1（现在 135°）'), findsOneWidget);
  });
  testWidgets('走到结算页能看到乐乐、星级、下一步', (t) async {
    t.view.physicalSize = const Size(900, 1800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(home: Ch04MirrorAimPage(sfx: _Rec())));
    for (final l in aimLevels) {
      final sol = solve(l)!;
      for (var i = 0; i < l.mirrors.length; i++) {
        for (var k = 0; k < 12; k++) {
          final f = find.byKey(Key('aim-mirror-$i'), skipOffstage: false);
          final b = t.widget<LxButton>(f);
          if (b.label == '转镜子${i + 1}（现在 ${sol[i]}°）') break;
          b.onPressed!();
          await t.pump();
        }
      }
      t
          .widget<LxButton>(
            find.byKey(const Key('aim-fire'), skipOffstage: false),
          )
          .onPressed!();
      await t.pump();
      t
          .widget<LxButton>(
            find.byKey(const Key('aim-next'), skipOffstage: false),
          )
          .onPressed!();
      await t.pump();
    }
    expect(find.byKey(const Key('aim-summary')), findsOneWidget);
    expect(find.byType(Mascot), findsOneWidget);
    expect(find.byType(LxStars), findsOneWidget);
    expect(find.text('下一步'), findsOneWidget);
    expect(find.text('回到课'), findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/ph_in_83_mirror_aim_settlement.png'),
    );
  });
  for (final w in [360.0, 900.0]) {
    testWidgets('PH-IN-84 宽 $w：第 3 关点舞台两面镜子都转，入射角=反射角', (t) async {
      t.view.physicalSize = Size(w, 1800);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(
        MaterialApp(
          home: Ch04MirrorAimPage(sfx: _Rec(), levels: [aimLevels[2]]),
        ),
      );
      final box = t.getTopLeft(find.byKey(const Key('aim-canvas')));
      final size = t.getSize(find.byKey(const Key('aim-canvas')));
      final u = size.height / 3 < size.width / 4
          ? size.height / 3
          : size.width / 4;
      final o = box + Offset((size.width - 4 * u) / 2, 0);
      // 点镜子 2 镜面端点附近（偏离中心约 0.42 格）
      await t.tapAt(o + Offset(2.4 * u + 0.3 * u, 0.8 * u - 0.3 * u));
      await t.pump();
      expect(find.text('转镜子2（现在 45°）'), findsOneWidget);
      await t.tapAt(o + Offset(2.4 * u, 2.4 * u));
      await t.pump();
      expect(find.text('转镜子1（现在 45°）'), findsOneWidget);
      await t.tap(find.byKey(const Key('aim-fire')));
      await t.pump();
      final tx = t.widget<Text>(find.byKey(const Key('aim-angles-0')));
      final m = RegExp(r'入射角 (\d+)°，反射角 (\d+)°').firstMatch(tx.data!)!;
      expect(m.group(1), m.group(2));
    });
  }
  testWidgets('PH-IN-84 第 1 关引导环完整包住「转镜子」按钮、不压发射按钮', (t) async {
    t.view.physicalSize = const Size(400, 1800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(home: Ch04MirrorAimPage(sfx: _Rec())));
    final ring = t.getRect(find.byKey(const Key('aim-guide-rotate')));
    final btn = t.getRect(find.byKey(const Key('aim-mirror-0')));
    expect(ring.contains(btn.topLeft) && ring.contains(btn.bottomRight), isTrue);
    final fire = t.getRect(find.byKey(const Key('aim-fire')));
    expect(ring.overlaps(fire), isFalse);
  });
}
