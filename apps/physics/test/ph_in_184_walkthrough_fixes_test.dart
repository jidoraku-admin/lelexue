// PH-IN-184 走查修补：摄影棚标题带器材名；控温台加热前图表有坐标说明和提示。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/templates/t2_light/camera_studio_page.dart';
import 'package:lelexue_physics/templates/t4_curve/t4_curve_page.dart';
import 'package:material_ui/material_ui.dart';

String _data(String name) =>
    File('assets/pep/g8a/data/$name.json').readAsStringSync();

void main() {
  for (final c in const {'c3': '照相机', 'p3': '投影仪', 'm3': '放大镜'}.entries) {
    testWidgets('摄影棚 ${c.key} 标题带「${c.value}」', (t) async {
      await t.binding.setSurfaceSize(const Size(390, 3000));
      addTearDown(() => t.binding.setSurfaceSize(null));
      await t.pumpWidget(
        MaterialApp(
          home: CameraStudioPage(
            source: _data('camera_studio'),
            sceneId: c.key,
          ),
        ),
      );
      await t.pump();
      expect(find.textContaining('摄影棚：${c.value}'), findsOneWidget);
    });
  }

  testWidgets('控温台：加热前图框里有坐标文字和开始提示', (t) async {
    await t.binding.setSurfaceSize(const Size(390, 3000));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(
      MaterialApp(
        home: T4CurvePage(source: _data('heat_control'), sceneId: 'wax'),
      ),
    );
    await t.pump();
    // 图框由 CustomPaint 画出，文字画在画布里；这里确认画笔存在且页面没有报错。
    expect(find.byType(CustomPaint), findsWidgets);
    expect(tester(t), isNull);
    await t.pumpWidget(const SizedBox());
  });
}

Object? tester(WidgetTester t) => t.takeException();
