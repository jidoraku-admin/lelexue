// PH-IN-158 golden：hub 包路径下读到知识点表后，学会了页名称表显示真实名称（不是空表）。
// 更新基准：flutter test --update-goldens test/ph_in_158_hub_names_golden_test.dart
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart'
    show AssetBundle, ByteData, FontLoader, StandardMessageCodec;
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/core/physics_assets.dart';
import 'package:lelexue_physics/data/knowledge_points.dart';
import 'package:lelexue_physics/growth/growth.dart';
import 'package:lelexue_physics/learned_overview.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

class _HubBundle extends AssetBundle {
  @override
  Future<ByteData> load(String key) async {
    final pk = physicsPackagedKey(knowledgePointsAsset);
    if (key == 'AssetManifest.bin') {
      return const StandardMessageCodec().encodeMessage(<String, Object>{
        pk: <Object>[],
      })!;
    }
    if (key != pk) throw StateError('404 $key');
    return ByteData.sublistView(
      Uint8List.fromList(
        utf8.encode(
          '{"knowledgePoints":['
          '{"id":"physics.g8.v1.u01.k001","unit":"ch01","name":"速度"},'
          '{"id":"physics.g8.v1.u01.k002","unit":"ch01","name":"参照物"}]}',
        ),
      ),
    );
  }

  @override
  Future<T> loadStructuredData<T>(
    String key,
    Future<T> Function(String value) parser,
  ) async => parser(await loadString(key));
}

void main() {
  testWidgets('PH-IN-158 golden：hub 路径读到的名称出现在学会了页', (t) async {
    await t.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.runAsync(() async {
      final loader = FontLoader('GoldenCjk');
      for (final f in [
        '../../packages/shared/assets/fonts/NotoSansSC-Regular-subset.ttf',
        '../../packages/shared/assets/fonts/NotoSansSC-Bold-subset.ttf',
      ]) {
        loader.addFont(
          Future.value(ByteData.sublistView(File(f).readAsBytesSync())),
        );
      }
      await loader.load();
    });
    final table = await t.runAsync(
      () => KnowledgePointRepository(_HubBundle()).load(),
    );
    final names = {for (final p in table!.points) p.id: p.name};
    final d = buildPhysicsLearned(
      growth: PhysicsGrowth(
        granted: {'${names.keys.first}#1', '${names.keys.last}#1'},
      ),
      names: names,
    );
    await t.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(fontFamily: 'GoldenCjk'),
        home: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: LearnedOverviewCard(subjects: [d], onOpen: (_, _) {}),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.textContaining('速度'), findsWidgets);
    expect(find.textContaining('参照物'), findsWidgets);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/ph_in_158_hub_names_390x844.png'),
    );
  });
}
