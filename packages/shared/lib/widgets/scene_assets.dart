/// 场景插画与角色图的统一取图位置（五科共用）。
///
/// 目录约定（都在 packages/shared/assets 下，追加新图只需放文件 + 在下面的登记表里加一行）：
///   scenes/<subject>/banner.webp             学科横幅（subject=home 为首页横幅）
///   scenes/<subject>/unitNN.webp             单元场景，NN 为两位单元序号（01、02…）
///   scenes/<subject>/lesson_uNN_lM.webp      某一课的情境舞台
///   characters/<name>.webp                   角色（透明背景）
///
/// 没有登记的资源一律返回 null：调用方退回主题色 + 角色，不报错，不画占位标记。
/// 用 `Image.asset(package: 'shared')`，所以 hub 以 path 依赖引用时也走 `packages/shared/...`
/// 的路径，独立运行和测试同样可用；无需再试两种路径。
library scene_assets;

import 'package:flutter/widgets.dart';

class SceneAssets {
  SceneAssets._();

  static const String package = 'shared';

  /// 已登记的资源（相对 packages/shared/assets 的路径）。新增图片时在这里加一行，
  /// 测试会核对：登记的文件都存在、目录里的图都已登记、pubspec 已登记目录。
  static const Set<String> registered = {
    'scenes/home/banner.webp',
    'scenes/math/banner.webp',
    'scenes/math/unit01.webp',
    'scenes/math/unit02.webp',
    'scenes/math/unit03.webp',
    'scenes/math/unit04.webp',
    'scenes/math/unit05.webp',
    'scenes/math/unit06.webp',
    'scenes/math/unit07.webp',
    'scenes/math/lesson_u01_l1.webp',
    'scenes/math/lesson_u01_l2.webp',
    'scenes/math/lesson_u01_l3.webp',
    'scenes/math/lesson_u02_l1.webp',
    'scenes/math/lesson_u02_l2.webp',
    'scenes/math/lesson_u02_l3.webp',
    'scenes/math/lesson_u02_l4.webp',
    'scenes/math/lesson_u02_l5.webp',
    'scenes/math/lesson_u02_l6.webp',
    'scenes/math/lesson_u02_l7.webp',
    'scenes/math/lesson_u03_l1.webp',
    'scenes/math/lesson_u03_l2.webp',
    'scenes/math/lesson_u03_l3.webp',
    'scenes/math/lesson_u03_l4.webp',
    'scenes/math/lesson_u03_l5.webp',
    'scenes/math/lesson_u03_l6.webp',
    'scenes/math/lesson_u04_l1.webp',
    'scenes/math/lesson_u04_l2.webp',
    'scenes/math/lesson_u04_l3.webp',
    'scenes/math/lesson_u04_l4.webp',
    'scenes/math/lesson_u04_l5.webp',
    'scenes/math/lesson_u04_l6.webp',
    'scenes/math/lesson_u04_l7.webp',
    'scenes/math/lesson_u04_l8.webp',
    'scenes/math/lesson_u05_l1.webp',
    'scenes/math/lesson_u05_l2.webp',
    'scenes/math/lesson_u05_l3.webp',
    'scenes/math/lesson_u05_l4.webp',
    'scenes/math/lesson_u05_l5.webp',
    'scenes/math/lesson_u06_l1.webp',
    'scenes/math/lesson_u06_l2.webp',
    'scenes/math/lesson_u06_l3.webp',
    'scenes/math/lesson_u06_l4.webp',
    'scenes/math/lesson_u06_l5.webp',
    'scenes/math/lesson_u06_l6.webp',
    'scenes/math/lesson_u07_l1.webp',
    'scenes/math/lesson_u07_l2.webp',
    'scenes/math/lesson_u07_l3.webp',
    'scenes/math/lesson_u07_l4.webp',
    'scenes/math/lesson_u07_l5.webp',
    'scenes/chemistry/lesson_u01_l1.webp',
    'scenes/chemistry/lesson_u01_l2.webp',
    'scenes/chemistry/lesson_u02_l1.webp',
    'scenes/chemistry/lesson_u02_l2.webp',
    'scenes/chemistry/lesson_u02_l3.webp',
    'scenes/chemistry/lesson_u02_l4.webp',
    'scenes/chemistry/lesson_u02_l5.webp',
    'scenes/chemistry/lesson_u03_l1.webp',
    'scenes/chemistry/lesson_u03_l2.webp',
    'scenes/chemistry/lesson_u03_l3.webp',
    'scenes/chemistry/lesson_u03_l4.webp',
    'scenes/chemistry/lesson_u04_l1.webp',
    'scenes/chemistry/lesson_u04_l2.webp',
    'scenes/chemistry/lesson_u04_l3.webp',
    'scenes/chemistry/lesson_u04_l4.webp',
    'scenes/chemistry/lesson_u04_l5.webp',
    'scenes/chemistry/lesson_u05_l1.webp',
    'scenes/chemistry/lesson_u05_l2.webp',
    'scenes/chemistry/lesson_u05_l3.webp',
    'scenes/chemistry/lesson_u06_l1.webp',
    'scenes/chemistry/lesson_u06_l2.webp',
    'scenes/chemistry/lesson_u06_l3.webp',
    'scenes/chemistry/lesson_u06_l4.webp',
    'scenes/chemistry/lesson_u06_l5.webp',
    'scenes/chemistry/lesson_u07_l1.webp',
    'scenes/chemistry/lesson_u07_l2.webp',
    'scenes/chemistry/lesson_u07_l3.webp',
    'scenes/chemistry/lesson_u07_l4.webp',
    'scenes/english/banner.webp',
    'scenes/english/unit01.webp',
    'scenes/english/unit02.webp',
    'scenes/english/unit03.webp',
    'scenes/english/unit04.webp',
    'scenes/english/unit05.webp',
    'scenes/english/unit06.webp',
    'scenes/chinese/banner.webp',
    'scenes/chinese/unit01.webp',
    'scenes/chinese/unit02.webp',
    'scenes/chinese/unit03.webp',
    'scenes/chinese/unit04.webp',
    'scenes/chinese/unit05.webp',
    'scenes/chinese/unit06.webp',
    'scenes/chinese/unit07.webp',
    'scenes/chinese/unit08.webp',
    'scenes/chinese/lesson_u02_l7.webp',
    'scenes/chinese/lesson_u04_l11.webp',
    'scenes/chinese/lesson_u04_l12.webp',
    'scenes/chinese/lesson_u05_l15.webp',
    'scenes/chinese/lesson_u06_l18.webp',
    'scenes/chinese/lesson_u06_l19.webp',
    'scenes/chinese/lesson_u08_l23.webp',
    'scenes/chinese/lesson_u08_l24.webp',
    'scenes/chinese/lesson_u08_l25.webp',
    'scenes/chinese/lesson_u01_l1.webp',
    'scenes/chinese/lesson_u01_l2.webp',
    'scenes/chinese/lesson_u01_l3.webp',
    'scenes/chinese/lesson_u02_l4.webp',
    'scenes/chinese/lesson_u02_l5.webp',
    'scenes/chinese/lesson_u02_l6.webp',
    'scenes/chinese/lesson_u03_l8.webp',
    'scenes/chinese/lesson_u03_l9.webp',
    'scenes/chinese/lesson_u03_l10.webp',
    'scenes/chinese/lesson_u04_l13.webp',
    'scenes/chinese/lesson_u05_l14.webp',
    'scenes/chinese/lesson_u06_l16.webp',
    'scenes/chinese/lesson_u06_l17.webp',
    'scenes/chinese/lesson_u07_l20.webp',
    'scenes/chinese/lesson_u07_l21.webp',
    'scenes/chinese/lesson_u07_l22.webp',
    'scenes/chinese/lesson_u08_l26.webp',
    'scenes/physics/banner.webp',
    'scenes/physics/unit01.webp',
    'scenes/physics/unit02.webp',
    'scenes/physics/unit03.webp',
    'scenes/physics/unit04.webp',
    'scenes/physics/unit05.webp',
    'scenes/physics/unit06.webp',
    'scenes/physics/lesson_u01_l1.webp',
    'scenes/physics/lesson_u01_l2.webp',
    'scenes/physics/lesson_u01_l3.webp',
    'scenes/physics/lesson_u02_l1.webp',
    'scenes/physics/lesson_u02_l2.webp',
    'scenes/physics/lesson_u02_l3.webp',
    'scenes/physics/lesson_u02_l4.webp',
    'scenes/physics/lesson_u02_l5.webp',
    'scenes/physics/lesson_u03_l1.webp',
    'scenes/physics/lesson_u03_l2.webp',
    'scenes/physics/lesson_u03_l3.webp',
    'scenes/physics/lesson_u03_l4.webp',
    'scenes/physics/lesson_u03_l5.webp',
    'scenes/physics/lesson_u04_l1.webp',
    'scenes/physics/lesson_u04_l3.webp',
    'scenes/physics/lesson_u04_l4.webp',
    'scenes/physics/lesson_u04_l5.webp',
    'scenes/physics/lesson_u05_l1.webp',
    'scenes/physics/lesson_u05_l2.webp',
    'scenes/physics/lesson_u05_l4.webp',
    'scenes/physics/lesson_u05_l5.webp',
    'scenes/physics/lesson_u06_l1.webp',
    'scenes/physics/lesson_u06_l2.webp',
    'scenes/physics/lesson_u06_l3.webp',
    'scenes/physics/lesson_u06_l4.webp',
    'scenes/chemistry/banner.webp',
    'scenes/chemistry/unit01.webp',
    'scenes/chemistry/unit02.webp',
    'scenes/chemistry/unit03.webp',
    'scenes/chemistry/unit04.webp',
    'scenes/chemistry/unit05.webp',
    'scenes/chemistry/unit06.webp',
    'scenes/chemistry/unit07.webp',
    'characters/lele_wave.webp',
    'characters/shishi_pencil.webp',
    'characters/shishi_explain.webp',
    'characters/zh_xiaoya_happy.webp',
    'characters/zh_xiaoya_explain.webp',
    'characters/en_frog_happy.webp',
    'characters/en_frog_explain.webp',
    'characters/ph_chen_explain.webp',
    'characters/ph_zixuan_hand.webp',
    'characters/ch_chen_beaker.webp',
    'characters/ch_ruoqing.webp',
  };

  static String _two(int n) => n.toString().padLeft(2, '0');

  /// 资源路径（相对 assets/）；未登记返回 null。
  static String? bannerPath(String subject) =>
      _ok('scenes/$subject/banner.webp');
  static String? unitPath(String subject, int unitIndex) =>
      _ok('scenes/$subject/unit${_two(unitIndex)}.webp');
  static String? lessonPath(String subject, int unitIndex, int lessonIndex) =>
      _ok('scenes/$subject/lesson_u${_two(unitIndex)}_l$lessonIndex.webp');
  static String? characterPath(String name) =>
      _ok('characters/$name.webp');

  static String? _ok(String p) => registered.contains(p) ? p : null;

  /// 全路径（含包前缀），给 AssetImage / 预缓存用。
  static String fullKey(String path) => 'packages/$package/assets/$path';

  static Widget? _image(
    String? path, {
    BoxFit fit = BoxFit.cover,
    AlignmentGeometry alignment = Alignment.center,
    double? width,
    double? height,
  }) {
    if (path == null) return null;
    return Image.asset(
      'assets/$path',
      package: package,
      fit: fit,
      alignment: alignment,
      width: width,
      height: height,
      excludeFromSemantics: true,
      // 读不到时什么都不画（退回外层的主题色），不报错。
      errorBuilder: (_, __, ___) => const SizedBox.shrink(),
    );
  }

  /// 学科横幅（subject：home/math/english/chinese/physics/chemistry）。无图 null。
  static Widget? banner(
    String subject, {
    BoxFit fit = BoxFit.cover,
    AlignmentGeometry alignment = Alignment.center,
  }) =>
      _image(bannerPath(subject), fit: fit, alignment: alignment);

  /// 单元场景，[unitIndex] 为单元序号（从 1 起）。无图 null。
  static Widget? unit(
    String subject,
    int unitIndex, {
    BoxFit fit = BoxFit.cover,
    AlignmentGeometry alignment = Alignment.center,
  }) =>
      _image(unitPath(subject, unitIndex), fit: fit, alignment: alignment);

  /// 单元小图缩略（单元卡/单元条用）：场景图一般主体偏右，裁切时靠右取；
  /// 有图返回缩略图，没有登记返回 [fallback]（可为 null，此时不占位）。
  static Widget? unitThumb(
    String subject,
    int? unitIndex, {
    Widget? fallback,
    AlignmentGeometry alignment = const Alignment(0.7, 0),
  }) {
    if (unitIndex == null) return fallback;
    return unit(subject, unitIndex, alignment: alignment) ?? fallback;
  }

  /// 某一课的情境舞台。无图 null。
  static Widget? lesson(
    String subject,
    int unitIndex,
    int lessonIndex, {
    BoxFit fit = BoxFit.cover,
    AlignmentGeometry alignment = Alignment.center,
  }) =>
      _image(lessonPath(subject, unitIndex, lessonIndex),
          fit: fit, alignment: alignment);

  /// 某一课的情境舞台；该课没登记时退回所在单元场景图（再没有就 null，由调用方用学科渐变）。
  /// 化学、英语等课图还没做齐的科目用这个取图，登记课图后自动换成课图，不用改调用方。
  /// 课图登记位置：在 [registered] 里加 `scenes/<科>/lesson_uNN_lM.webp`。
  static Widget? lessonOrUnit(
    String subject,
    int unitIndex,
    int lessonIndex, {
    BoxFit fit = BoxFit.cover,
    AlignmentGeometry alignment = Alignment.center,
  }) =>
      lesson(subject, unitIndex, lessonIndex, fit: fit, alignment: alignment) ??
      unit(subject, unitIndex, fit: fit, alignment: alignment);

  /// 角色（透明背景）；按 [height] 或 [width] 缩放，等比。无图 null。
  static Widget? character(
    String name, {
    double? width,
    double? height,
    BoxFit fit = BoxFit.contain,
    AlignmentGeometry alignment = Alignment.center,
  }) =>
      _image(characterPath(name),
          fit: fit, alignment: alignment, width: width, height: height);
}
