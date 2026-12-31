// 物理资源读取（全面自评 2026-12-13）：hub 以 path 依赖引用物理包时，
// 物理的资源只在 `packages/lelexue_physics/` 前缀下；独立运行与测试时不带前缀。
// 两种路径依次尝试，页面代码继续写 `assets/...` 即可。
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart' show LxColors;

import 'catalog.dart';

const String physicsPackage = 'lelexue_physics';

String physicsPackagedKey(String key) => 'packages/$physicsPackage/$key';

bool _isRootManifest(String key) =>
    key == 'AssetManifest.bin' ||
    key == 'AssetManifest.bin.json' ||
    key == 'AssetManifest.json' ||
    key == 'FontManifest.json';

/// 先按原路径读，失败再按包路径读。
/// 不继承 CachingAssetBundle：缓存交给 rootBundle，避免测试中缓存挂起（英语、化学踩过）。
class PhysicsAssetBundle extends AssetBundle {
  PhysicsAssetBundle([AssetBundle? parent]) : _parent = parent ?? rootBundle;

  final AssetBundle _parent;

  /// 在 hub 中资源只在包路径下：首次包路径成功后记住，之后包路径优先，避免每个文件先 404 一次（S-76-e）。
  static bool _packagedFirst = false;

  /// hub 启动时调用：资源一定在包路径下，直接包路径优先，省掉第一次读 `assets/editions.json` 的 404 探测。
  static void preferPackaged() => _packagedFirst = true;

  /// 测试用：恢复默认顺序。
  static void resetOrder() => _packagedFirst = false;

  @override
  Future<ByteData> load(String key) async {
    if (key.startsWith('packages/')) return _parent.load(key);
    // 资源清单、字体清单只在根目录，不走包路径（否则 hub 里每次先 404 一次）。
    if (_isRootManifest(key)) return _parent.load(key);
    if (_packagedFirst) {
      try {
        return await _parent.load(physicsPackagedKey(key));
      } catch (_) {
        return _parent.load(key);
      }
    }
    try {
      return await _parent.load(key);
    } catch (_) {
      final r = await _parent.load(physicsPackagedKey(key));
      _packagedFirst = true;
      return r;
    }
  }

  @override
  Future<T> loadStructuredData<T>(
    String key,
    Future<T> Function(String value) parser,
  ) async => parser(await loadString(key));
}

/// 读取文本资源（两种路径依次尝试）。
Future<String> loadPhysicsString(String key) async {
  if (PhysicsAssetBundle._packagedFirst) {
    try {
      return await rootBundle.loadString(physicsPackagedKey(key));
    } catch (_) {
      return rootBundle.loadString(key);
    }
  }
  try {
    return await rootBundle.loadString(key);
  } catch (_) {
    final r = await rootBundle.loadString(physicsPackagedKey(key));
    PhysicsAssetBundle._packagedFirst = true;
    return r;
  }
}

/// 先查资源清单再选路径：独立运行用 [key]，hub 引用用包路径，避免先请求裸路径得 404（PH-IN-158）。
/// 清单读不到时原样返回 [key]，由后续读取按原有顺序回退。
Future<String> resolvePhysicsKey(AssetBundle bundle, String key) async {
  if (key.startsWith('packages/')) return key;
  try {
    final keys = (await AssetManifest.loadFromAssetBundle(bundle)).listAssets();
    if (keys.contains(key)) return key;
    final packaged = physicsPackagedKey(key);
    if (keys.contains(packaged)) return packaged;
  } catch (_) {}
  return key;
}

/// 给物理入口包一层资源包，使 DefaultAssetBundle、Image.asset、SvgPicture.asset 在 hub 中也能读到物理资源。
///
/// [wide] 为 true 时不套 [PhysicsContentWidth] 的 840 窄版心：学科页、课页（学）自己按共通版心分档
/// （1000–1599 为 1200，≥1600 为 1580）铺满；其余玩法页仍是 840，不受影响。
Widget withPhysicsAssets(Widget child, {bool wide = false}) => DefaultAssetBundle(
  bundle: PhysicsAssetBundle(),
  child: wide ? child : PhysicsContentWidth(child: child),
);

/// 本册数据文件路径：`<册根>/data/<name>`；册根来自目录（`catalog.json` 的 `root`），代码不写死版本与册。
String physicsData(String name) => '${PhysicsCatalog.current.root}data/$name';

/// 本册学习数据路径：`<册根>/learn/<name>`。
String physicsLearn(String name) => '${PhysicsCatalog.current.root}learn/$name';

/// 宽屏内容区最大宽（五科统一口径，PH-IN-12）。
const physicsMaxContentWidth = 840.0;

/// 全局内容区：最大宽 [physicsMaxContentWidth] 并居中，窄屏不受影响，不再整屏拉伸。
class PhysicsContentWidth extends StatelessWidget {
  const PhysicsContentWidth({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => ColoredBox(
    // 两侧空白与中间同一底色（不再是白底）。
    color: LxColors.background,
    child: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: physicsMaxContentWidth),
        child: child,
      ),
    ),
  );
}

/// 物理内部打开新页面用的路由：新页面挂在外层（hub）Navigator 下，
/// 不在 [withPhysicsAssets] 之内，须在路由里再包一层，否则 hub 中读不到题库。
MaterialPageRoute<T> physicsRoute<T>(Widget page, {bool wide = false}) =>
    MaterialPageRoute<T>(builder: (_) => withPhysicsAssets(page, wide: wide));
