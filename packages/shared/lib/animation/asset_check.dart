/// 动画素材格式核对（S-41-c）。
///
/// 依据 docs/architecture/shared/animation-delivery-spec.md 第 2、3 节。
/// 纯 Dart，不依赖任何引擎；输入为路径、字节与镜头表是否存在，输出问题列表。
library asset_check;

import 'dart:convert';

import 'animation.dart';

/// Lottie 单文件上限（字节）。
const int lottieMaxBytes = 150 * 1024;

/// Rive 单文件上限（字节）。
const int riveMaxBytes = 200 * 1024;

/// Lottie 帧率上限。
const int lottieMaxFps = 30;

/// 一项核对问题。
class AssetIssue {
  const AssetIssue(this.rule, this.message);

  /// 对应规范条款，例如 `2.2`。
  final String rule;
  final String message;

  @override
  String toString() => '[$rule] $message';
}

/// 资源键对应的相对路径（不含扩展名）：`chemistry.c1.beaker_fix` -> `chemistry/c1/beaker_fix`。
String assetPathForKey(AnimationKey key) => key.value.replaceAll('.', '/');

/// 核对 Lottie json（规范第 2 节）。空列表表示通过。
List<AssetIssue> checkLottie({
  required AnimationKey key,
  required String relativePath,
  required List<int> bytes,
  required bool hasShotsFile,
}) {
  final issues = <AssetIssue>[];
  final expected = '${assetPathForKey(key)}.json';
  if (relativePath != expected) {
    issues.add(AssetIssue('2.1', '路径应为 $expected，实际 $relativePath'));
  }
  if (bytes.length > lottieMaxBytes) {
    issues.add(AssetIssue('2.4', '体积 ${bytes.length} 字节超过 $lottieMaxBytes'));
  }
  if (!hasShotsFile) {
    issues.add(const AssetIssue('4', '缺少同目录镜头表 <素材名>.shots.md'));
  }
  Object? doc;
  try {
    doc = jsonDecode(utf8.decode(bytes));
  } catch (_) {
    issues.add(const AssetIssue('2', '不是合法的 UTF-8 JSON'));
    return issues;
  }
  if (doc is! Map) {
    issues.add(const AssetIssue('2', '根节点不是对象'));
    return issues;
  }
  final fr = doc['fr'];
  if (fr is! num) {
    issues.add(const AssetIssue('2.4', '缺少帧率 fr'));
  } else if (fr > lottieMaxFps) {
    issues.add(AssetIssue('2.4', '帧率 $fr 超过 $lottieMaxFps fps'));
  }
  final assets = doc['assets'];
  if (assets is List &&
      assets.any(
        (a) => a is Map && (a.containsKey('p') || a.containsKey('u')),
      )) {
    issues.add(const AssetIssue('2.2', '含内嵌或外链位图资源，须转矢量'));
  }
  final layers = doc['layers'];
  if (layers is List) {
    // ty: 2 图片层，5 文字层。
    if (layers.any((l) => l is Map && l['ty'] == 2)) {
      issues.add(const AssetIssue('2.2', '含图片层，只用矢量形状层'));
    }
    if (layers.any((l) => l is Map && l['ty'] == 5)) {
      issues.add(const AssetIssue('2.3', '含文字层，文字不入动画'));
    }
  }
  if (doc['fonts'] != null) {
    issues.add(const AssetIssue('2.3', '含外部字体'));
  }
  if (_hasExpression(doc)) {
    issues.add(const AssetIssue('2.3', '含表达式'));
  }
  return issues;
}

bool _hasExpression(Object? node) {
  if (node is Map) {
    final x = node['x'];
    if (x is String && x.isNotEmpty && node.containsKey('k')) return true;
    return node.values.any(_hasExpression);
  }
  if (node is List) return node.any(_hasExpression);
  return false;
}

/// 核对 Rive 文件（规范第 3 节中可在字节层面核对的部分：文件头、体积、路径、镜头表）。
/// 状态机名与输入名须由首个 `.riv` 在封装内验四态切换（规范 3.5），此处不核对。
List<AssetIssue> checkRive({
  required AnimationKey key,
  required String relativePath,
  required List<int> bytes,
  required bool hasShotsFile,
}) {
  final issues = <AssetIssue>[];
  final expected = '${assetPathForKey(key)}.riv';
  if (relativePath != expected) {
    issues.add(AssetIssue('3', '路径应为 $expected，实际 $relativePath'));
  }
  if (bytes.length > riveMaxBytes) {
    issues.add(AssetIssue('3.4', '体积 ${bytes.length} 字节超过 $riveMaxBytes'));
  }
  // Rive 二进制文件以 "RIVE" 魔数开头。
  final magic = bytes.length < 4
      ? ''
      : String.fromCharCodes(bytes.sublist(0, 4));
  if (magic != 'RIVE') {
    issues.add(const AssetIssue('3', '文件头不是 RIVE'));
  }
  if (!hasShotsFile) {
    issues.add(const AssetIssue('4', '缺少同目录镜头表 <素材名>.shots.md'));
  }
  return issues;
}

/// 按类型分派核对；simulation 无素材文件，只核对是否有镜头表。
List<AssetIssue> checkAnimationAsset({
  required AnimationKey key,
  required AnimationKind kind,
  required String relativePath,
  required List<int> bytes,
  required bool hasShotsFile,
}) {
  switch (kind) {
    case AnimationKind.oneShot:
      return checkLottie(
        key: key,
        relativePath: relativePath,
        bytes: bytes,
        hasShotsFile: hasShotsFile,
      );
    case AnimationKind.stateMachine:
      return checkRive(
        key: key,
        relativePath: relativePath,
        bytes: bytes,
        hasShotsFile: hasShotsFile,
      );
    case AnimationKind.simulation:
      return hasShotsFile
          ? const []
          : const [AssetIssue('4', 'simulation 须交镜头表与参数表')];
  }
}
