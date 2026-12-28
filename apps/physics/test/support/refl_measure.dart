import 'package:material_ui/material_ui.dart' show Slider;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// 反射观测：把激光笔转到某个入射角（滑块），再点「量一量」。
Future<void> reflMeasure(WidgetTester tester, int deg) async {
  const angles = [20, 30, 45, 60];
  final slider = tester.widget<Slider>(find.byKey(const Key('refl-slider')));
  slider.onChanged!(angles.indexOf(deg).toDouble());
  await tester.pump();
  await tester.tap(find.byKey(const Key('refl-measure')));
  await tester.pump();
}
