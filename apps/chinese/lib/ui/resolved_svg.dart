// CH-204：按运行环境一次选对资源键，避免先 404 再回退。
// 单独运行时资源键是 `assets/...`；被 hub 引用时是 `packages/lelexue_chinese/assets/...`。
// 读 AssetManifest 判断哪个键存在，只加载存在的那一个。
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

final Map<AssetBundle, Future<Set<String>>> _manifestKeys = {};

Future<Set<String>> _keysOf(AssetBundle bundle) => _manifestKeys.putIfAbsent(
  bundle,
  () =>
      AssetManifest.loadFromAssetBundle(bundle)
          .then((m) => m.listAssets().toSet()),
);

/// 清缓存（测试用）。
void resetResolvedSvgCache() => _manifestKeys.clear();

/// 从候选路径（不带包前缀，按优先级）里选出第一个存在的资源键。
/// [package] 为空时每个路径先试本包根、再试 `packages/lelexue_chinese/`；
/// 传了 [package] 则只试包路径。都不存在时返回 null。
Future<String?> resolveChineseAsset(
  AssetBundle bundle,
  List<String> paths, {
  String? package,
}) async {
  final keys = await _keysOf(bundle);
  for (final p in paths) {
    final candidates = package != null
        ? ['packages/$package/$p']
        : [p, 'packages/lelexue_chinese/$p'];
    for (final k in candidates) {
      if (keys.contains(k)) return k;
    }
  }
  return null;
}

/// 按候选路径显示第一个存在的 SVG；都不存在或清单读不到时不显示。
class ResolvedSvg extends StatefulWidget {
  const ResolvedSvg({
    super.key,
    required this.paths,
    this.package,
    this.fit = BoxFit.contain,
  });

  final List<String> paths;
  final String? package;
  final BoxFit fit;

  @override
  State<ResolvedSvg> createState() => _ResolvedSvgState();
}

class _ResolvedSvgState extends State<ResolvedSvg> {
  Future<String?>? _future;
  AssetBundle? _bundle;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _refresh();
  }

  @override
  void didUpdateWidget(ResolvedSvg old) {
    super.didUpdateWidget(old);
    if (old.package != widget.package ||
        old.paths.join('|') != widget.paths.join('|')) {
      _refresh(force: true);
    }
  }

  void _refresh({bool force = false}) {
    final bundle = DefaultAssetBundle.of(context);
    if (!force && _future != null && identical(bundle, _bundle)) return;
    _bundle = bundle;
    _future = resolveChineseAsset(
      bundle,
      widget.paths,
      package: widget.package,
    ).catchError((Object _) => null);
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<String?>(
    future: _future,
    builder: (context, snap) {
      final key = snap.data;
      if (key == null) return const SizedBox.shrink();
      return SvgPicture.asset(key, bundle: _bundle, fit: widget.fit);
    },
  );
}
