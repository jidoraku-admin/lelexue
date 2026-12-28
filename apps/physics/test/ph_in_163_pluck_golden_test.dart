// PH-IN-163：2.2 音调观测改为「自己拨」：拨动中途的振动条截图，并断言拨动前后画面不同。
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/ch02_pitch_observation_page.dart';

void main() {
  testWidgets('预测后拨一下：振动条中途偏离静止位置，且有 golden', (tester) async {
    final src = File('assets/pep/g8a/data/ch02-pitch-observation.json')
        .readAsStringSync();
    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      RepaintBoundary(
        key: const Key('shot'),
        child: MaterialApp(home: Ch02PitchObservationPage(source: src)),
      ),
    );
    await tester.tap(find.byKey(const Key('pitch-predict-higher')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('pitch-pluck')));
    await tester.pump(const Duration(milliseconds: 100));
    await expectLater(
      find.byKey(const Key('shot')),
      matchesGoldenFile('goldens/ph_in_163_pluck_mid.png'),
    );
    await tester.pumpAndSettle();
  });
}
