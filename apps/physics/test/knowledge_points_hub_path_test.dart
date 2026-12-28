import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/core/physics_assets.dart';
import 'package:lelexue_physics/data/knowledge_points.dart';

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
          '{"knowledgePoints":[{"id":"k1","unit":"ch01","name":"测"}]}',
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
    expect(t.points.single.id, 'k1');
    expect(b.loads.contains(knowledgePointsAsset), isFalse);
  });
}
