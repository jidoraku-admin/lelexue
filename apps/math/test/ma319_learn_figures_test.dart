// MA-300 补图：每个静态配图编号都能画出来（窄屏、宽屏不抛错），数据里写的 visual 都是已知编号。
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/learn/learn_visual.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('各单元学页数据里的 visual 都是已知编号', () {
    for (var u = 1; u <= 7; u++) {
      final raw = jsonDecode(
        File('assets/pep/g3a/learn/unit0$u.json').readAsStringSync(),
      );
      for (final l in raw['lessons'] as List) {
        for (final s in l['screens'] as List) {
          final v = s['visual'];
          if (v != null) {
            expect(
              learnVisualKnown(v as String),
              isTrue,
              reason: '${l['lessonId']} 用了未知配图 $v',
            );
          }
        }
      }
    }
  });

  for (final width in const [330.0, 800.0]) {
    testWidgets('逐个画出静态配图，宽 ${width.toInt()} 不抛错', (t) async {
      for (final id in learnVisualIds) {
        await t.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Center(
                child: SizedBox(
                  width: width,
                  child: LearnVisual(id: id),
                ),
              ),
            ),
          ),
        );
        expect(find.byKey(Key('learn-visual-$id')), findsOneWidget, reason: id);
        expect(tester(t), isNull, reason: id);
      }
    });
  }
}

Object? tester(WidgetTester t) => t.takeException();
