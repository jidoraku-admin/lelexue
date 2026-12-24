import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/boss_figure.dart';

void main() {
  testWidgets('血量下降时 Boss 形象变色抖动，结束后复位', (tester) async {
    Widget app(int hp) => MaterialApp(
      home: Scaffold(body: BossFigure(hp: hp, maxHp: 6)),
    );
    Color? color() =>
        (tester
                    .widget<Container>(find.byKey(const Key('boss-figure')))
                    .decoration!
                as BoxDecoration)
            .color;
    await tester.pumpWidget(app(6));
    final normal = color();
    await tester.pumpWidget(app(5));
    await tester.pump(const Duration(milliseconds: 100));
    expect(color(), isNot(normal));
    await tester.pump(const Duration(milliseconds: 500));
    expect(color(), normal);
  });
}
