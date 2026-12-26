// PH-IN-103 golden：物理「学会了／再玩一次更牢」卡（用 buildPhysicsLearned 的真实输出），
// 空进度 / 部分进度 / 全部学会 × 390×844 / 1280×800；并点到底校验直达路由。
// 更新基准：flutter test --update-goldens test/ph_in_103_learned_golden_test.dart
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart' show FontLoader;
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/growth/growth.dart';
import 'package:lelexue_physics/learned_overview.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/growth/learned_overview.dart';
import 'package:shared/widgets/widgets.dart';

void main() {
  final names = {'a': '速度', 'b': '参照物', 'c': '平均速度'};
  SubjectLearned build(List<String> keys) => buildPhysicsLearned(
      growth: PhysicsGrowth(granted: keys.toSet()), names: names);

  final cases = <String, SubjectLearned>{
    'empty': build([]),
    'partial': build(['a#1', 'a#2', 'b#1', 'c#1']),
    'all': build(['a#2', 'b#2', 'c#2']),
  };
  const sizes = <String, Size>{
    '390x844': Size(390, 844),
    '1280x800': Size(1280, 800),
  };

  Widget app(SubjectLearned d, void Function(SubjectCode, ReplayItem)? open) =>
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(fontFamily: 'GoldenCjk'),
        home: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: LearnedOverviewCard(subjects: [d], onOpen: open),
          ),
        ),
      );

  Future<void> loadFonts(WidgetTester t) async {
    await t.runAsync(() async {
      final loader = FontLoader('GoldenCjk');
      for (final f in [
        '../../packages/shared/assets/fonts/NotoSansSC-Regular-subset.ttf',
        '../../packages/shared/assets/fonts/NotoSansSC-Bold-subset.ttf',
      ]) {
        loader.addFont(
            Future.value(ByteData.sublistView(File(f).readAsBytesSync())));
      }
      await loader.load();
    });
  }

  for (final cs in cases.entries) {
    for (final s in sizes.entries) {
      testWidgets('PH-IN-103 golden：${cs.key} @${s.key}', (t) async {
        await t.binding.setSurfaceSize(s.value);
        addTearDown(() => t.binding.setSurfaceSize(null));
        await loadFonts(t);
        await t.pumpWidget(app(cs.value, (_, _) {}));
        await t.pumpAndSettle();
        expect(find.textContaining('薄弱'), findsNothing);
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('goldens/ph_in_103_learned_${cs.key}_${s.key}.png'),
        );
      });
    }
  }

  testWidgets('PH-IN-103 部分进度：点「再玩一次更牢」条目直达物理入口', (t) async {
    await t.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => t.binding.setSurfaceSize(null));
    final log = <(SubjectCode, ReplayItem)>[];
    await t.pumpWidget(app(cases['partial']!, (s, i) => log.add((s, i))));
    expect(find.text('学会了 1 个'), findsOneWidget);
    expect(find.text('再玩一次更牢 2 个'), findsOneWidget);
    await t.tap(find.text('参照物 ›'));
    await t.pump();
    expect(log, hasLength(1));
    expect(log.single.$1, SubjectCode.physics);
    expect(log.single.$2.lessonRoute, '/subjects/physics');
  });
}
