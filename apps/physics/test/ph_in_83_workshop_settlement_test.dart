import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/ch02_workshop_soundproof.dart';
import 'package:lelexue_physics/ch02_workshop_soundproof_page.dart';
import 'package:lelexue_physics/ch03_workshop_kitchen.dart';
import 'package:lelexue_physics/ch03_workshop_kitchen_page.dart';
import 'package:lelexue_physics/ch05_workshop_telescope.dart';
import 'package:lelexue_physics/ch05_workshop_telescope_page.dart';
import 'package:material_ui/material_ui.dart';

import 'support/settlement_expect.dart';

// PH-IN-83：三个工坊完成后换成统一结算页，能看到乐乐、星级、回到课按钮。
String _read(String n) =>
    File('assets/pep/g8a/data/$n.json').readAsStringSync();

Future<void> _show(WidgetTester tester, Widget w) async {
  tester.view.physicalSize = const Size(900, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(body: SingleChildScrollView(child: w)),
    ),
  );
}

void main() {
  testWidgets('隔音工坊完成：结算页有乐乐、星级、按钮', (tester) async {
    final d = parseSoundproofData(_read('ch02-workshop-soundproof'));
    await _show(
      tester,
      Ch02WorkshopDoneView(data: d, predictionOk: true, attempt: 1),
    );
    expectSettlementShown();
    expect(find.text('回到课'), findsOneWidget);
  });

  testWidgets('厨房工坊完成：结算页有乐乐、星级、按钮', (tester) async {
    final d = parseKitchenData(_read('ch03-workshop-kitchen'));
    await _show(
      tester,
      Ch03WorkshopDoneView(data: d, predictionOk: false, attempt: 3),
    );
    expectSettlementShown();
    expect(find.text('回到课'), findsOneWidget);
  });

  testWidgets('望远镜工坊完成：结算页有乐乐、星级、按钮', (tester) async {
    final d = parseTelescopeData(_read('ch05-workshop-telescope'));
    await _show(
      tester,
      Ch05WorkshopDoneView(data: d, predictionOk: true, attempt: 2),
    );
    expectSettlementShown();
    expect(find.text('回到课'), findsOneWidget);
  });
}
