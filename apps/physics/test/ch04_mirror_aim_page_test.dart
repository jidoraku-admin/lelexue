import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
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
}
