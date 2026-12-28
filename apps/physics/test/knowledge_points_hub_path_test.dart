import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/core/physics_assets.dart';
import 'package:lelexue_physics/data/knowledge_points.dart';
import 'package:lelexue_physics/growth/growth.dart';

// PH-IN-158：hub 中知识点表只在包路径下，读取不得先请求裸路径（控制台 404）。
class _HubBundle extends AssetBundle {
  final loads = <String>[];
  @override
  Future<ByteData> load(String key) async {
    loads.add(key);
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
          '{"knowledgePoints":[{"id":"physics.g8.v1.u01.k001","unit":"ch01","name":"速度","bossPoint":"boss"}]}',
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
  TestWidgetsFlutterBinding.ensureInitialized();
  test('hub 包路径下读知识点表且不请求裸路径', () async {
    final b = _HubBundle();
    final t = await KnowledgePointRepository(b).load();
    expect(t.points.single.id, 'physics.g8.v1.u01.k001');
    expect(b.loads.contains(knowledgePointsAsset), isFalse);
    // 等价于控制台记录：修后只请求清单与包路径，没有裸路径 404。
    expect(b.loads, ['AssetManifest.bin', physicsPackagedKey(knowledgePointsAsset)]);
  });

  test('修后 serverKnowledgePointId 能从包路径表取到映射（内容影响已修）', () async {
    final t = await KnowledgePointRepository(_HubBundle()).load();
    expect(serverKnowledgePointId(t, 'physics.ch01.boss'), 'physics.g8.v1.u01.k001');
    // 表为空（修前现象）时拿不到映射
    expect(serverKnowledgePointId(null, 'physics.ch01.boss'), isNull);
  });
}
