import 'package:material_ui/material_ui.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../content/chemistry_assets.dart';

/// 化学插画/缩略图：按当前资源包读取 SVG；读不到时显示空白占位，不抛错。
class ChemSvg extends StatelessWidget {
  const ChemSvg(
    this.assetPath, {
    super.key,
    this.size,
    this.fit = BoxFit.contain,
  });

  final String assetPath;
  final double? size;
  final BoxFit fit;

  /// 每个父资源包只包一次，保证 flutter_svg 的缓存键稳定（避免每次重建重新加载）。
  static final Expando<AssetBundle> _wrapped = Expando<AssetBundle>();

  /// hub 里化学资源只在 packages/lelexue_chemistry/ 下（C-IN-230）：在默认包外套一层，清单里有包路径资源就直接先读包路径，否则先原路径、失败回退。
  static AssetBundle bundleFor(AssetBundle parent) {
    if (parent is ChemistryAssetBundle) return parent;
    return _wrapped[parent] ??= ChemistryAssetBundle(parent, true);
  }

  @override
  Widget build(BuildContext context) => SvgPicture.asset(
    assetPath,
    bundle: bundleFor(DefaultAssetBundle.of(context)),
    width: size,
    height: size,
    fit: fit,
    placeholderBuilder: (_) => SizedBox(width: size, height: size),
  );
}
