import 'package:material_ui/material_ui.dart';
import 'package:flutter_svg/flutter_svg.dart';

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
    bundle: DefaultAssetBundle.of(context),
    width: size,
    height: size,
    fit: fit,
    placeholderBuilder: (_) => SizedBox(width: size, height: size),
  );
}
