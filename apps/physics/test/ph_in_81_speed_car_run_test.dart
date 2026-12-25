import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/templates/t1_param/speed_track_page.dart';
import 'package:material_ui/material_ui.dart';

// PH-IN-81 ⑥：赛道测速场拖旗后点「放小车」，小车真的从起点向旗子跑（决定 0094 截图）。
void main() {
  testWidgets('⑥ 拖旗后放小车，小车跑到一半时截图', (t) async {
    await t.binding.setSurfaceSize(const Size(390, 1000));
    addTearDown(() => t.binding.setSurfaceSize(null));
    final src = File('assets/pep/g8a/data/speed_track.json').readAsStringSync();
    await t.pumpWidget(
      MaterialApp(home: SpeedTrackPage(source: src, sceneId: 'track-b1')),
    );
    await t.drag(find.byKey(const Key('st-track')), const Offset(200, 0));
    await t.pump();
    final run = find.byKey(const Key('st-run'));
    await t.ensureVisible(run);
    await t.tap(run);
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    expect(t.takeException(), isNull);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/ph_in_81_speed_car_run.png'),
    );
    await t.pumpAndSettle(const Duration(seconds: 4));
  });
}
