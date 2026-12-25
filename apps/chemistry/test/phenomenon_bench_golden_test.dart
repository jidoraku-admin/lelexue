import 'dart:convert';
import 'dart:io';

import 'package:lelexue_chemistry/content/phenomenon_model.dart';
import 'package:lelexue_chemistry/slices/phenomenon/phenomenon_bench.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

final _scenes = parsePhenomenonScenes(
  File('assets/rj/g9a/data/chemistry_phenomena.json').readAsStringSync(),
);

void main() {
  test('C-IN-108：27 个场景每一幕都有统一模板的画面参数（look）', () {
    for (final e in _scenes.entries) {
      for (final f in e.value.scenes) {
        expect(f.look, isNotNull, reason: '${e.key} 第 ${f.at} 幕缺 look');
        expect(f.look!['v'], isA<String>(), reason: '${e.key} 缺器材 v');
      }
    }
    final raw = jsonDecode(
      File('assets/rj/g9a/data/chemistry_phenomena.json').readAsStringSync(),
    );
    expect((raw['scenes'] as Map).length, _scenes.length);
  });

  testWidgets('现象预测实验台总图（每个场景每一幕）', (tester) async {
    tester.view.physicalSize = const Size(1560, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final cells = <Widget>[];
    for (final e in _scenes.entries) {
      for (var i = 0; i < e.value.scenes.length; i++) {
        final f = e.value.scenes[i];
        cells.add(
          SizedBox(
            width: 240,
            height: 160,
            child: PhenomenonBench(
              from: i > 0 ? e.value.scenes[i - 1].look : null,
              to: f.look!,
            ),
          ),
        );
      }
    }
    await tester.pumpWidget(
      RepaintBoundary(
        key: const Key('sheet'),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: ColoredBox(
            color: const Color(0xFFFFFFFF),
            child: Wrap(spacing: 6, runSpacing: 6, children: cells),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    await expectLater(
      find.byKey(const Key('sheet')),
      matchesGoldenFile('goldens/phenomenon_bench_sheet.png'),
    );
  });
}
