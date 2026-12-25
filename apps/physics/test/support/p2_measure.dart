import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/p2_measure_bench.dart';

/// 像学生一样把测量台走一遍：把标记拖到终点线、记下路程、出发计时、小车到终点时按停。
Future<void> measureP2(WidgetTester tester) async {
  // 已经测完（例如改答案重交）就不再重测。
  if (find.byKey(const Key('p2-time-chip')).evaluate().isNotEmpty) return;
  final bench = tester.widget<P2MeasureBench>(find.byType(P2MeasureBench));
  await tester.ensureVisible(find.byKey(const Key('p2-marker')));
  tester.widget<Slider>(find.byKey(const Key('p2-marker'))).onChanged!(
    bench.distanceM,
  );
  await tester.pump();
  await tester.ensureVisible(find.byKey(const Key('p2-measure-dist')));
  await tester.tap(find.byKey(const Key('p2-measure-dist')));
  await tester.pump();
  await tester.ensureVisible(find.byKey(const Key('p2-timer-start')));
  await tester.tap(find.byKey(const Key('p2-timer-start')));
  await tester.pump();
  // 真实最多跑 4 s；小车到终点时秒表正好是题目时间。
  final real = bench.timeS < 4 ? bench.timeS : 4.0;
  await tester.pump(Duration(milliseconds: (real * 1000).round()));
  await tester.ensureVisible(find.byKey(const Key('p2-measure-time')));
  await tester.tap(find.byKey(const Key('p2-measure-time')));
  await tester.pump();
}
