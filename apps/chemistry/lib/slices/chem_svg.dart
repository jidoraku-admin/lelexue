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

  @override
  Widget build(BuildContext context) => SvgPicture.asset(
    assetPath,
    // hub 里资源只在包路径下：包一层先原路径、失败回退包路径，不再 404（C-IN-230）。
    bundle: ChemistryAssetBundle(DefaultAssetBundle.of(context)),
    width: size,
    height: size,
    fit: fit,
    placeholderBuilder: (_) => SizedBox(width: size, height: size),
  );
}
