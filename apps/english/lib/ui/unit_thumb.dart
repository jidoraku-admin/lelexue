import '../data/english_assets.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../data/unit_index.dart';

/// 单元缩略图（视觉 v2 §4）：读不到图时回退学科主插画，不显示占位字。
class UnitThumb extends StatelessWidget {
  const UnitThumb({super.key, required this.asset, this.size = 56});

  final String asset;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: SvgPicture.asset(bundle: englishBundle, 
        asset,
        width: size,
        height: size,
        errorBuilder: (context, error, stack) =>
            SvgPicture.asset(bundle: englishBundle, fallbackThumbAsset, width: size, height: size),
      ),
    );
  }
}
