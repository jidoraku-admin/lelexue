import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/ch04_mirror_aim_page.dart';

void main() {
  testWidgets('转镜子→发射→过关', (t) async {
    await t.pumpWidget(const MaterialApp(home: Ch04MirrorAimPage()));
    await t.tap(find.byKey(const Key('aim-fire')));
    await t.pump();
    expect(find.byKey(const Key('aim-miss')), findsOneWidget);
    await t.tap(find.byKey(const Key('aim-mirror-0')));
    await t.pump();
    await t.tap(find.byKey(const Key('aim-fire')));
    await t.pump();
    expect(find.byKey(const Key('aim-angles-0')), findsOneWidget);
    expect(find.byKey(const Key('aim-next')), findsOneWidget);
  });
}
