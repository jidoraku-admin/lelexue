import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/templates/t1_param/frame_window_page.dart';
import 'package:lelexue_physics/templates/t1_param/speed_track_page.dart';
import 'package:material_ui/material_ui.dart';

import '../support/settlement_expect.dart';

// PH-IN-83：窗外列车、测速场走到结算页，能看到乐乐、星级、下一步。
void main() {
  testWidgets('窗外列车：选对参照物后点下一步，到结算页', (t) async {
    final src = File('assets/pep/g8a/data/frame_window.json')
        .readAsStringSync();
    await t.binding.setSurfaceSize(const Size(500, 1400));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(
      MaterialApp(
        home: FrameWindowPage(source: src, sceneId: 'luggage'),
      ),
    );
    await t.tap(find.byKey(const Key('fw-ref-carriage')));
    await t.pump();
    await t.ensureVisible(find.byKey(const Key('fw-submit')));
    await t.tap(find.byKey(const Key('fw-submit')));
    await t.pump();
    await t.ensureVisible(find.byKey(const Key('fw-next')));
    await t.tap(find.byKey(const Key('fw-next')));
    await t.pump(const Duration(milliseconds: 500));
    expect(find.byKey(const Key('fw-finished')), findsOneWidget);
    expectSettlementShown();
  });

  testWidgets('测速场：答对后点下一步，到结算页', (t) async {
    final src = File('assets/pep/g8a/data/speed_track.json').readAsStringSync();
    await t.binding.setSurfaceSize(const Size(500, 1400));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(
      MaterialApp(
        home: SpeedTrackPage(source: src, sceneId: 'track-b1'),
      ),
    );
    await t.drag(find.byKey(const Key('st-track')), const Offset(200, 0));
    await t.pump();
    await t.enterText(find.byKey(const Key('st-input')), '2');
    await t.tap(find.byKey(const Key('st-submit')));
    await t.pump();
    await t.tap(find.byKey(const Key('st-next')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('st-finished')), findsOneWidget);
    expectSettlementShown();
  });
}
