import 'package:flutter/foundation.dart' show FlutterError;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/unit01/shishi_guide.dart';

// MA-190：hub 引用时石狮图只在包前缀下，不得先请求裸路径（404）。
class _Bundle extends CachingAssetBundle {
  _Bundle(this.keys);
  final List<String> keys;
  final List<String> requested = [];

  @override
  Future<ByteData> load(String key) async {
    requested.add(key);
    if (key == 'AssetManifest.bin') {
      final entries = <Object?, Object?>{};
      for (final k in keys) {
        entries[k] = [
          <Object?, Object?>{'asset': k},
        ];
      }
      return const StandardMessageCodec().encodeMessage(entries)!;
    }
    throw FlutterError('not found $key');
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('hub：清单只有包路径时选包路径，不请求裸路径', () async {
    final b = _Bundle(['packages/lelexue_math/$shishiAssetKey']);
    expect(await resolveShishiKey(b), 'packages/lelexue_math/$shishiAssetKey');
    expect(b.requested.contains(shishiAssetKey), isFalse);
  });
  test('独立运行：清单有裸路径时选裸路径', () async {
    final b = _Bundle([shishiAssetKey]);
    expect(await resolveShishiKey(b), shishiAssetKey);
  });
  test('清单读不到时回退裸路径', () async {
    final b = _Bundle([]);
    expect(await resolveShishiKey(b), shishiAssetKey);
  });
}
