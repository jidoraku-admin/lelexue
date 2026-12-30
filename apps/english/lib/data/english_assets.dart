// 英语资源读取（全面自评 2026-12-13）：hub 以 path 依赖引用英语包时，
// 英语的资源只在 `packages/lelexue_english/` 前缀下；独立运行与测试时不带前缀。
// 两种路径依次尝试，数据文件路径继续写 `assets/...` 即可。
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

String englishPackagedKey(String key) => 'packages/lelexue_english/$key';

bool _isManifestKey(String key) =>
    key == 'AssetManifest.bin' ||
    key == 'AssetManifest.bin.json' ||
    key == 'AssetManifest.json' ||
    key == 'FontManifest.json';

/// 先按原路径读，失败再按包路径读。不另设缓存，缓存交给 rootBundle（测试框架会在用例之间清空它）。
class EnglishAssetBundle extends AssetBundle {
  EnglishAssetBundle([AssetBundle? parent]) : _parent = parent ?? rootBundle;

  final AssetBundle _parent;

  /// 在 hub 中资源只在包路径下：首次包路径成功后记住，之后包路径优先，避免每个文件先 404 一次（S-76-e）。
  static bool _packagedFirst = false;

  /// 是否已用资源清单判定过形态（只判一次，判定不发网络请求）。
  static bool _decided = false;

  /// 测试用：恢复默认顺序。
  static void resetOrder() {
    _packagedFirst = false;
    _decided = false;
  }

  Future<T> _either<T>(String key, Future<T> Function(String k) read) async {
    if (key.startsWith('packages/')) return read(key);
    // 资源清单是整个应用的，只在根路径下；不能拼包前缀去读
    //（hub 里会请求 assets/packages/lelexue_english/AssetManifest.bin.json，404）。
    if (_isManifestKey(key)) return read(key);
    // 第一次读之前先用资源清单判定是不是 hub 形态，第一个请求就用对路径
    //（重玩复验：首页打开时 assets/assets/data/pep/index.json 先 404 一次）。
    if (!_decided) {
      _decided = true;
      await englishPackagedFirst(bundle: _parent);
    }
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
AssetBundle englishBundle = EnglishAssetBundle();

/// 测试用：换上带假册夹具的资源包（见 test/fake_volume_test.dart）；传 null 恢复默认。
@visibleForTesting
void debugSetEnglishBundle(AssetBundle? bundle) =>
    englishBundle = bundle ?? EnglishAssetBundle();

/// 给入口包一层资源包，使 DefaultAssetBundle、Image.asset、SvgPicture.asset 在 hub 中也能读到英语资源。
Widget withEnglishAssets(Widget child) =>
    DefaultAssetBundle(bundle: englishBundle, child: child);

/// 当前是否为 hub 形态（资源只在包路径下）。首次调用用资源清单判断（不发请求），之后复用。
/// 与 [EnglishAssetBundle] 共用「包路径优先」标记，使第一次请求就是正确路径（EN-T-700）。
Future<bool> englishPackagedFirst({AssetBundle? bundle}) async {
  if (EnglishAssetBundle._packagedFirst) return true;
  try {
    final m = await AssetManifest.loadFromAssetBundle(bundle ?? rootBundle);
    final assets = m.listAssets();
    if (!assets.contains('assets/audio/audio_index.json') &&
        assets.contains(
          'packages/lelexue_english/assets/audio/audio_index.json',
        )) {
      EnglishAssetBundle._packagedFirst = true;
    }
  } catch (_) {}
  return EnglishAssetBundle._packagedFirst;
}

/// 播放时使用的 AudioCache 前缀：hub 为包前缀，独立运行为默认 `assets/`。
Future<String> englishAudioPrefix({AssetBundle? bundle}) async =>
    await englishPackagedFirst(bundle: bundle)
    ? 'packages/lelexue_english/assets/'
    : 'assets/';

/// 播放 assets/ 下的音频（[path] 不带 assets/ 前缀）。先判定形态，第一次请求即用正确前缀；
/// Web 上 play 遇 404 不同步抛错，所以不能靠失败回退。
Future<void> playEnglishAsset(AudioPlayer player, String path) async {
  final prefix = await englishAudioPrefix();
  if (prefix != 'assets/') player.audioCache = AudioCache(prefix: prefix);
  try {
    await player.play(AssetSource(path));
  } catch (_) {
    if (prefix == 'assets/') {
      player.audioCache = AudioCache(
        prefix: 'packages/lelexue_english/assets/',
      );
      await player.play(AssetSource(path));
    } else {
      rethrow;
    }
  }
}
