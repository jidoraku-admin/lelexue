import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared/widgets/widgets.dart';
import 'package:lelexue_physics/audio/sfx_cues.dart';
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
}
