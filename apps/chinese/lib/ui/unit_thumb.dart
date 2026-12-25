// 单元缩略图（CH-71，视觉 v2 §4）：图路径来自 toc.json 的 thumb 字段，相对册目录（S-54-a）；
// 缺图或读不到时回退学科主插画 assets/art/zi-seed.svg，不显示占位字。
import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../data/asset_paths.dart';
import '../domain/textbook_toc.dart';

/// 回退用的学科主插画。
const unitThumbFallback = 'assets/art/zi-seed.svg';

/// 缩略图资源路径（不带包前缀）；单元没有 thumb 时返回回退图。
String unitThumbAsset(
  TextbookUnit? unit, {
  String edition = defaultChineseEdition,
  String volume = defaultChineseVolume,
}) {
  final t = unit?.thumb;
  if (t == null || t.isEmpty) return unitThumbFallback;
  return '${chineseVolumeDir(edition: edition, volume: volume)}/$t';
}

/// 64×64 单元缩略图。
class UnitThumb extends StatelessWidget {
  const UnitThumb({
    super.key,
    required this.unit,
    this.size = 64,
    this.edition = defaultChineseEdition,
    this.volume = defaultChineseVolume,
    this.package,
  });

  final TextbookUnit? unit;
  final double size;
  final String edition;
  final String volume;

  /// hub 引用时传 lelexue_chinese。
  final String? package;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: size,
    height: size,
    // 单独运行时资源在本包根下；被 hub 引用时在 packages/lelexue_chinese 下。
    // 没传 package 时先试原路径，读不到再试包路径，最后才用主插画，避免 hub 里是一块空色。
    child: SvgPicture.asset(
      unitThumbAsset(unit, edition: edition, volume: volume),
      package: package,
      fit: BoxFit.contain,
      errorBuilder: (_, _, _) => package != null
          ? SvgPicture.asset(unitThumbFallback, package: package)
          : SvgPicture.asset(
              unitThumbAsset(unit, edition: edition, volume: volume),
              package: 'lelexue_chinese',
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) => SvgPicture.asset(
                unitThumbFallback,
                package: 'lelexue_chinese',
                errorBuilder: (_, _, _) => SvgPicture.asset(unitThumbFallback),
              ),
            ),
    ),
  );
}
