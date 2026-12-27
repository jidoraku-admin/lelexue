import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Future<List<Map<String, dynamic>>> gaugeScenes() async {
  final raw = File('assets/pep/g8a/data/t3_gauge_ruler.json')
      .readAsStringSync();
  return (jsonDecode(raw)['scenes'] as List).cast<Map<String, dynamic>>();
}

/// 把量具读数台打到结算页：每题试每个起点匹配的场景，读准为止。
Future<void> playGauge(WidgetTester tester) async {
  final scenes = await tester.runAsync(gaugeScenes) ?? const [];
  for (var round = 0; round < 5; round++) {
    final label = tester.widget<Text>(find.byKey(const Key('t3-start'))).data!;
    final start = double.parse(
      RegExp(r'在 ([\d.]+) cm').firstMatch(label)!.group(1)!,
    );
    for (final s in scenes.where(
      (s) => (s['objStart'] as num).toDouble() == start,
    )) {
      final len = (s['objLength'] as num).toDouble();
      tester.widget<Slider>(find.byKey(const Key('t3-base'))).onChanged!(
        double.parse((start + len).toStringAsFixed(1)),
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('t3-submit')));
      await tester.pump();
      if (find.byKey(const Key('t3-solved')).evaluate().isNotEmpty) break;
    }
    expect(find.byKey(const Key('t3-solved')), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('t3-next')));
    await tester.tap(find.byKey(const Key('t3-next')));
    await tester.pump();
  }
}
