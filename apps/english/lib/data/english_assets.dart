// 英语资源读取（全面自评 2026-12-13）：hub 以 path 依赖引用英语包时，
// 英语的资源只在 `packages/lelexue_english/` 前缀下；独立运行与测试时不带前缀。
// 两种路径依次尝试，数据文件路径继续写 `assets/...` 即可。
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

String englishPackagedKey(String key) => 'packages/lelexue_english/$key';

/// 先按原路径读，失败再按包路径读。不另设缓存，缓存交给 rootBundle（测试框架会在用例之间清空它）。
class EnglishAssetBundle extends AssetBundle {
  EnglishAssetBundle([AssetBundle? parent]) : _parent = parent ?? rootBundle;

  final AssetBundle _parent;

  /// 在 hub 中资源只在包路径下：首次包路径成功后记住，之后包路径优先，避免每个文件先 404 一次（S-76-e）。
  static bool _packagedFirst = false;

  /// 测试用：恢复默认顺序。
  static void resetOrder() => _packagedFirst = false;

  Future<T> _either<T>(String key, Future<T> Function(String k) read) async {
    if (key.startsWith('packages/')) return read(key);
    if (_packagedFirst) {
      try {
        return await read(englishPackagedKey(key));
      } catch (_) {
        return read(key);
      }
    }
    try {
      return await read(key);
    } catch (_) {
      final r = await read(englishPackagedKey(key));
      _packagedFirst = true;
      return r;
    }
  }

  @override
  Future<ByteData> load(String key) => _either(key, _parent.load);

  @override
  Future<String> loadString(String key, {bool cache = true}) =>
      _either(key, (k) => _parent.loadString(k, cache: cache));

  @override
  Future<T> loadStructuredData<T>(
    String key,
    Future<T> Function(String value) parser,
  ) => _either(key, (k) => _parent.loadStructuredData(k, parser));

  @override
  void evict(String key) {
    _parent.evict(key);
    _parent.evict(englishPackagedKey(key));
  }

  @override
  void clear() => _parent.clear();
}

/// 英语页面默认使用的资源包（代替 rootBundle）。
final AssetBundle englishBundle = EnglishAssetBundle();

/// 给入口包一层资源包，使 DefaultAssetBundle、Image.asset、SvgPicture.asset 在 hub 中也能读到英语资源。
Widget withEnglishAssets(Widget child) =>
    DefaultAssetBundle(bundle: englishBundle, child: child);

/// 播放 assets/ 下的音频（[path] 不带 assets/ 前缀）；本包路径失败时改用 hub 的包路径。
Future<void> playEnglishAsset(AudioPlayer player, String path) async {
  try {
    await player.play(AssetSource(path));
  } catch (_) {
    player.audioCache = AudioCache(prefix: 'packages/lelexue_english/assets/');
    await player.play(AssetSource(path));
  }
}
