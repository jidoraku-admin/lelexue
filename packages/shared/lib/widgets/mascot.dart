/// 吉祥物「乐乐」与学科主插画（视觉 v2，S-58-d；docs/architecture/shared/ui-visual-v2.md §2、§4）。
/// 全部为原创静态 SVG（0043：无循环动画）。
library mascot;

import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// 吉祥物 6 姿势。
enum MascotPose {
  hello('mascot_hello'), // 打招呼
  happy('mascot_happy'), // 开心（答对/结算）
  think('mascot_think'), // 想一想（答错讲解）
  cheer('mascot_cheer'), // 加油（继续学习）
  sleep('mascot_sleep'), // 睡觉（休息提示）
  lost('mascot_lost'); // 找不到（404/断网）

  const MascotPose(this.asset);
  final String asset;
}

/// 学科主插画对应的资源名；code 为 english/math/chinese/physics/chemistry。
const List<String> kSubjectIllustrationCodes = [
  'english',
  'math',
  'chinese',
  'physics',
  'chemistry',
];

const String _pkg = 'shared';

String brandAssetPath(String name) => 'assets/brand/$name.svg';

/// 吉祥物组件。
class Mascot extends StatelessWidget {
  const Mascot(this.pose, {super.key, this.size = 120, this.semanticLabel = '乐乐'});

  final MascotPose pose;
  final double size;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) => SvgPicture.asset(
        brandAssetPath(pose.asset),
        package: _pkg,
        width: size,
        height: size,
        semanticsLabel: semanticLabel,
      );
}

/// 学科主插画（学科卡右下角、学科横幅）。
class SubjectIllustration extends StatelessWidget {
  const SubjectIllustration(this.code, {super.key, this.size = 96});

  final String code;
  final double size;

  @override
  Widget build(BuildContext context) {
    assert(kSubjectIllustrationCodes.contains(code), '未知学科：$code');
    return SvgPicture.asset(
      brandAssetPath('subject_$code'),
      package: _pkg,
      width: size,
      height: size,
      excludeFromSemantics: true,
    );
  }
}

/// 空状态插画。
class EmptyStateIllustration extends StatelessWidget {
  const EmptyStateIllustration({super.key, this.width = 200});

  final double width;

  @override
  Widget build(BuildContext context) => SvgPicture.asset(
        brandAssetPath('empty_state'),
        package: _pkg,
        width: width,
        excludeFromSemantics: true,
      );
}

/// 标志：吉祥物头像 + 「乐乐学」字标（字标用 Text，随包字体渲染）。
class LelexueLogo extends StatelessWidget {
  const LelexueLogo({super.key, this.height = 40});

  final double height;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SvgPicture.asset(
            brandAssetPath('logo_avatar'),
            package: _pkg,
            width: height,
            height: height,
            excludeFromSemantics: true,
          ),
          SizedBox(width: height * 0.25),
          Text(
            '乐乐学',
            style: TextStyle(
              fontSize: height * 0.5,
              fontWeight: FontWeight.w800,
              color: const Color(0xFFE8650F),
            ),
          ),
        ],
      );
}
