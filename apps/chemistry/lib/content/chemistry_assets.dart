// 化学资源读取（全面自评 2026-12-13）：hub 以 path 依赖引用化学包时，
// 化学的资源只在 `packages/lelexue_chemistry/` 前缀下；独立运行与测试时不带前缀。
// 两种路径依次尝试，数据文件路径继续写 `assets/...` 即可。
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter/services.dart';

String chemistryPackagedKey(String key) => 'packages/lelexue_chemistry/$key';

/// 先按原路径读，失败再按包路径读。不另设缓存，缓存交给 rootBundle（测试框架会在用例之间清空它）。
class ChemistryAssetBundle extends AssetBundle {
  ChemistryAssetBundle([AssetBundle? parent]) : _parent = parent ?? rootBundle;

  final AssetBundle _parent;

  /// 在 hub 中资源只在包路径下：首次包路径成功后记住，之后包路径优先，避免每个文件先 404 一次（S-76-e）。
  static bool _packagedFirst = false;

  /// 测试用：恢复默认顺序。
  static void resetOrder() => _packagedFirst = false;

  /// 打包清单里的全部资源名。有清单就直接选对路径，不再先读一个不存在的路径（网络里会留下 404）。
  /// 只缓存读完的结果（不缓存进行中的 Future），避免测试里跨用例复用别的用例的 Future。
  Set<String>? _keys;
  bool _manifestTried = false;

  Future<Set<String>?> _assetKeys() async {
    if (_keys != null || _manifestTried) return _keys;
    try {
      final m = await AssetManifest.loadFromAssetBundle(_parent);
      _keys = m.listAssets().toSet();
    } catch (_) {
      // 读不到清单（测试用的假资源包等）：回到先试再退的老办法。
    }
    _manifestTried = true;
    return _keys;
  }

  Future<T> _either<T>(String key, Future<T> Function(String k) read) async {
    if (key.startsWith('packages/')) return read(key);
    final keys = await _assetKeys();
    if (keys != null) {
      final packaged = chemistryPackagedKey(key);
      if (!keys.contains(key) && keys.contains(packaged)) {
        _packagedFirst = true;
        return read(packaged);
      }
      if (keys.contains(key)) return read(key);
    }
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

final AssetBundle _defaultChemistryBundle = ChemistryAssetBundle();
AssetBundle? _chemistryBundleOverride;

/// 化学页面默认使用的资源包（代替 rootBundle）。
AssetBundle get chemistryBundle =>
    _chemistryBundleOverride ?? _defaultChemistryBundle;

/// 仅测试用：换上一个叠加了假册数据的资源包；传 null 恢复。
@visibleForTesting
void setChemistryBundleForTest(AssetBundle? bundle) =>
    _chemistryBundleOverride = bundle;

/// 仅测试用：真实的默认资源包（叠加假册时作为兜底）。
@visibleForTesting
AssetBundle get defaultChemistryBundleForTest => _defaultChemistryBundle;
