import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// 吉祥物「乐乐」姿势（S-58-d，依据 docs/architecture/shared/ui-visual-v2.md §2）。
/// 只用静态图，不做循环动画（0043）。
enum MascotPose { hello, happy, think, cheer, sleep, notFound }

/// 共通品牌与插画资源路径（S-58-d）。资源随 packages/shared 发布。
class LxBrandAssets {
  const LxBrandAssets._();

  static const String package = 'shared';
  static const String _dir = 'assets/brand';

  static const Map<MascotPose, String> mascot = {
    MascotPose.hello: '$_dir/lele_hello.svg',
    MascotPose.happy: '$_dir/lele_happy.svg',
    MascotPose.think: '$_dir/lele_think.svg',
    MascotPose.cheer: '$_dir/lele_cheer.svg',
    MascotPose.sleep: '$_dir/lele_sleep.svg',
    MascotPose.notFound: '$_dir/lele_notfound.svg',
  };

  /// 头像标志（顶栏、登录页；「乐乐学」字标由 Text 渲染）。
  static const String logo = '$_dir/logo.svg';

  /// 空状态与出错插画。
  static const String emptyState = '$_dir/empty_state.svg';
  static const String errorState = '$_dir/error_state.svg';

  /// 五科主插画，键为学科代码（english/math/chinese/physics/chemistry）。
  static const Map<String, String> subject = {
    'english': '$_dir/subject_english.svg',
    'math': '$_dir/subject_math.svg',
    'chinese': '$_dir/subject_chinese.svg',
    'physics': '$_dir/subject_physics.svg',
    'chemistry': '$_dir/subject_chemistry.svg',
  };

  /// 全部资源路径（测试与预加载用）。
  static List<String> get all => [
        ...mascot.values,
        logo,
        emptyState,
        errorState,
        ...subject.values,
      ];
}

/// 吉祥物组件：按姿势显示对应静态 SVG。
class Mascot extends StatelessWidget {
  const Mascot(this.pose, {super.key, this.size = 96, this.semanticLabel});

  final MascotPose pose;
  final double size;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    return SvgPicture.asset(
      LxBrandAssets.mascot[pose]!,
      package: LxBrandAssets.package,
      width: size,
      height: size,
      semanticsLabel: semanticLabel ?? '吉祥物乐乐',
    );
  }
}

/// 学科主插画组件。未知学科代码显示吉祥物打招呼姿势兜底。
class SubjectIllustration extends StatelessWidget {
  const SubjectIllustration(this.subject, {super.key, this.size = 92});

  final String subject;
  final double size;

  @override
  Widget build(BuildContext context) {
    final path = LxBrandAssets.subject[subject];
    if (path == null) return Mascot(MascotPose.hello, size: size);
    return SvgPicture.asset(path,
        package: LxBrandAssets.package, width: size, height: size);
  }
}
