// 化学资源读取（全面自评 2026-12-13）：hub 以 path 依赖引用化学包时，
// 化学的资源只在 `packages/lelexue_chemistry/` 前缀下；独立运行与测试时不带前缀。
// 两种路径依次尝试，数据文件路径继续写 `assets/...` 即可。
import 'package:flutter/services.dart';

String chemistryPackagedKey(String key) => 'packages/lelexue_chemistry/$key';

/// 先按原路径读，失败再按包路径读。不另设缓存，缓存交给 rootBundle（测试框架会在用例之间清空它）。
class ChemistryAssetBundle extends AssetBundle {
  ChemistryAssetBundle([AssetBundle? parent, this.probeManifest = false])
    : _parent = parent ?? rootBundle;

  final AssetBundle _parent;

  /// 为 true 时首次读取前先查资源清单（单元图用；数据文件沿用原顺序，避免多一次等待）。
  final bool probeManifest;

  /// 在 hub 中资源只在包路径下：首次包路径成功后记住，之后包路径优先，避免每个文件先 404 一次（S-76-e）。
  static bool _packagedFirst = false;

  /// 测试用：恢复默认顺序。
  static void resetOrder() {
    _packagedFirst = false;
    _probed = null;
  }

  static Future<void>? _probed;

  /// 首次读取前查一次资源清单：清单里有包路径下的化学资源就直接先读包路径，hub 里不再出现原路径 404（C-IN-230）。
  Future<void> _probe() => _probed ??= () async {
    try {
      final m = await AssetManifest.loadFromAssetBundle(_parent);
      if (m.listAssets().any(
        (a) => a.startsWith('packages/lelexue_chemistry/'),
      )) {
        _packagedFirst = true;
      }
    } catch (_) {
      // 读不到清单就沿用「先原路径、失败回退」。
    }
  }();

  Future<T> _either<T>(String key, Future<T> Function(String k) read) async {
    if (key.startsWith('packages/')) return read(key);
    if (probeManifest) await _probe();
    if (_packagedFirst) {
      try {
        return await read(chemistryPackagedKey(key));
      } catch (_) {
        return read(key);
      }
    }
    try {
      return await read(key);
    } catch (_) {
      final r = await read(chemistryPackagedKey(key));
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
    _parent.evict(chemistryPackagedKey(key));
  }

  @override
  void clear() => _parent.clear();
}

/// 化学页面默认使用的资源包（代替 rootBundle）。
final AssetBundle chemistryBundle = ChemistryAssetBundle();
