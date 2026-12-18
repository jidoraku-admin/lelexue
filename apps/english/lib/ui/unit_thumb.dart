import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../data/english_assets.dart';

/// 英语学科主插画：单元缺图或图读取失败时的回退（视觉 v2 §4：缺图时显示学科主插画，不显示占位字）。
const String englishFallbackArt = 'assets/art/tuantuan.svg';

/// 单元缩略图（64×64，视觉 v2 §5.3）。图路径由目录数据（index.json 的 thumb）提供，不写死。
class UnitThumb extends StatelessWidget {
  const UnitThumb({super.key, this.asset, this.size = 64});

  final String? asset;
  final double size;

  /// 实际要显示的资源：声明了且能读到则用声明的，否则回退主插画。
  static Future<String> resolve(String? asset) async {
    if (asset == null || asset.isEmpty) return englishFallbackArt;
    try {
      await englishBundle.load(asset);
      return asset;
    } catch (_) {
      return englishFallbackArt;
    }
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: FutureBuilder<String>(
        future: resolve(asset),
        builder: (context, snap) {
          final path = snap.data;
          if (path == null) return const SizedBox.shrink();
          return ClipRRect(
            borderRadius: BorderRadius.circular(size * 0.22),
            child: SvgPicture.asset(
              path,
              bundle: englishBundle,
              width: size,
              height: size,
              fit: BoxFit.contain,
              semanticsLabel: '单元插图',
            ),
          );
        },
      ),
    );
  }
}
