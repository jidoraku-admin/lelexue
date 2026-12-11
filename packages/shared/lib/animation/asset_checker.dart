/// 动画素材格式核对（S-41-c）。
///
/// 依据 animation-delivery-spec.md 第 2、3、7 节：不含任何引擎依赖，
/// 只检查素材的文件名、体积与 Lottie json 内容，返回问题列表（空表示通过）。
library asset_checker;

import 'dart:convert';

import 'animation.dart';

const int lottieMaxBytes = 150 * 1024;
const int riveMaxBytes = 200 * 1024;
const int lottieMaxFps = 30;

final RegExp _fileName = RegExp(r'^[a-z0-9_]+\.(json|riv)$');

/// 资源键对应的相对路径：`chemistry.c1.beaker_fix` -> `chemistry/c1/beaker_fix.<ext>`。
String assetPathForKey(AnimationKey key, AnimationKind kind) {
  switch (kind) {
    case AnimationKind.oneShot:
      return '${key.value.replaceAll('.', '/')}.json';
    case AnimationKind.stateMachine:
      return '${key.value.replaceAll('.', '/')}.riv';
    case AnimationKind.simulation:
      throw ArgumentError('simulation 无素材文件，只交镜头表与参数表');
  }
}

/// 核对 Lottie json。[path] 为相对路径，[bytes] 为文件内容。
List<String> checkLottie(String path, List<int> bytes) {
  final issues = <String>[];
  final name = path.split('/').last;
  if (!_fileName.hasMatch(name) || !name.endsWith('.json')) {
    issues.add('文件名只能用小写英文、数字、下划线: $name');
  }
  if (bytes.length > lottieMaxBytes) {
    issues.add('超过 150 KB: ${bytes.length} 字节');
  }
  Object? doc;
  try {
    doc = jsonDecode(utf8.decode(bytes));
  } catch (_) {
    return [...issues, '不是合法的 json'];
  }
  if (doc is! Map<String, dynamic>) return [...issues, '根节点不是对象'];
  final fr = doc['fr'];
  if (fr is! num) {
    issues.add('缺少帧率 fr');
  } else if (fr > lottieMaxFps) {
    issues.add('帧率 $fr 超过 $lottieMaxFps fps');
  }
  final w = doc['w'], h = doc['h'];
  if (w is! num || h is! num || w <= 0 || h <= 0) issues.add('缺少画布尺寸 w/h');
  final ip = doc['ip'], op = doc['op'];
  if (fr is num && fr > 0 && ip is num && op is num && op > ip) {
    final seconds = (op - ip) / fr;
    // 概念动画 30–60 秒，特效 ≤ 3 秒；中间时长由镜头表说明，这里只拦超过 60 秒。
    if (seconds > 60) {
      issues.add('单段时长 ${seconds.toStringAsFixed(1)} 秒超过 60 秒');
    }
  }
  if (_containsEmbeddedImage(doc['assets'])) issues.add('含内嵌位图（须转矢量）');
  if (_hasExpression(doc['layers']) || _hasExpression(doc['assets'])) {
    issues.add('含表达式');
  }
  final fonts = doc['fonts'];
  if (fonts != null &&
      (fonts is! Map || (fonts['list'] as List?)?.isNotEmpty == true)) {
    issues.add('含外部字体');
  }
  if (_hasTextLayer(doc['layers'])) issues.add('含文字层（字幕由应用层叠加）');
  return issues;
}

/// 核对 Rive 文件：只做体积、文件名与头部魔数检查
/// （状态机内容待首个真实 .riv，S-11-d 遗留 2）。
List<String> checkRive(String path, List<int> bytes) {
  final issues = <String>[];
  final name = path.split('/').last;
  if (!_fileName.hasMatch(name) || !name.endsWith('.riv')) {
    issues.add('文件名只能用小写英文、数字、下划线: $name');
  }
  if (bytes.length > riveMaxBytes) issues.add('超过 200 KB: ${bytes.length} 字节');
  if (bytes.length < 4 || String.fromCharCodes(bytes.take(4)) != 'RIVE') {
    issues.add('不是 Rive 文件（头部不是 RIVE）');
  }
  return issues;
}

/// 核对注册项：路径须与资源键一致，镜头表同目录同名。
List<String> checkRegistration(
    AnimationKey key, AnimationKind kind, String assetPath, String shotsPath) {
  if (kind == AnimationKind.simulation) {
    return [if (assetPath.isNotEmpty) 'simulation 不应有素材文件'];
  }
  final issues = <String>[];
  final expected = assetPathForKey(key, kind);
  if (assetPath != expected) issues.add('素材路径应为 $expected，实为 $assetPath');
  final shots = expected.replaceFirst(RegExp(r'\.(json|riv)$'), '.shots.md');
  if (shotsPath != shots) issues.add('镜头表路径应为 $shots，实为 $shotsPath');
  return issues;
}

bool _containsEmbeddedImage(Object? assets) =>
    assets is List &&
    assets.any((a) =>
        a is Map &&
        ((a['p'] is String && (a['p'] as String).startsWith('data:')) ||
            a['e'] == 1));

bool _hasTextLayer(Object? layers) =>
    layers is List && layers.any((l) => l is Map && l['ty'] == 5);

bool _hasExpression(Object? node) {
  if (node is Map) {
    if (node['x'] is String && (node['x'] as String).isNotEmpty) return true;
    return node.values.any(_hasExpression);
  }
  if (node is List) return node.any(_hasExpression);
  return false;
}

final RegExp _authoredBy =
    RegExp(r'authored_by`?\s*[=:：]\s*`?(ai\+human|ai|human)\b');
final RegExp _authoredCell = RegExp(r'\|\s*(ai\+human|ai|human)\s*\|');

/// 核对 SOURCES.md 来源记录（0048，pipeline 第 4 节）：必须声明 authored_by
/// （ai / human / ai+human），且每个素材（相对路径或文件名）都被记录。
List<String> checkSourcesRecord(String sourcesMd, Iterable<String> assetPaths) {
  final issues = <String>[];
  if (!_authoredBy.hasMatch(sourcesMd) && !_authoredCell.hasMatch(sourcesMd)) {
    issues.add('来源记录缺少 authored_by（ai / human / ai+human）');
  }
  for (final p in assetPaths) {
    final name = p.split('/').last;
    if (!sourcesMd.contains(p) && !sourcesMd.contains(name)) {
      issues.add('来源记录未列出素材: $p');
    }
  }
  return issues;
}

/// 整包核对（AI 生产流程交付，pipeline 第 5 节）：[files] 为相对路径到内容，
/// 含 SOURCES.md（任一层级）。按扩展名分派到各核对器，并核对来源记录覆盖全部素材。
/// 返回「路径 -> 问题」，空表示通过；镜头表 `.shots.md` 与 SOURCES.md 本身不算素材。
Map<String, List<String>> checkDeliveryPackage(Map<String, List<int>> files) {
  final result = <String, List<String>>{};
  final assets = <String>[];
  String? sources;
  String? sourcesPath;
  files.forEach((path, bytes) {
    final name = path.split('/').last;
    if (name == 'SOURCES.md') {
      sources = utf8.decode(bytes, allowMalformed: true);
      sourcesPath = path;
      return;
    }
    if (name.endsWith('.shots.md')) return;
    final List<String> issues;
    if (name.endsWith('.json')) {
      issues = checkLottie(path, bytes);
    } else if (name.endsWith('.riv')) {
      issues = checkRive(path, bytes);
    } else if (name.endsWith('.svg') || name.endsWith('.webp')) {
      issues = checkStaticImage(path, bytes);
    } else {
      issues = ['不支持的交付文件类型: $name'];
    }
    assets.add(path);
    if (issues.isNotEmpty) result[path] = issues;
  });
  if (assets.isNotEmpty) {
    final s = sources;
    final issues =
        s == null ? ['交付包缺少 SOURCES.md'] : checkSourcesRecord(s, assets);
    if (issues.isNotEmpty) result[sourcesPath ?? 'SOURCES.md'] = issues;
  }
  return result;
}

const int staticImageMaxBytes = 150 * 1024;

final RegExp _imageName = RegExp(r'^[a-z0-9-]+\.(svg|webp)$');

/// 核对静态图（asset-production-pipeline.md 第 5 节）：SVG 或 WebP、
/// 命名为小写英文、数字与连字符、单张不超过 150 KB。
List<String> checkStaticImage(String path, List<int> bytes) {
  final issues = <String>[];
  final name = path.split('/').last;
  if (!_imageName.hasMatch(name)) {
    issues.add('静态图只收 svg/webp，文件名只能用小写英文、数字与连字符: $name');
  }
  if (bytes.length > staticImageMaxBytes) {
    issues.add('超过 150 KB: ${bytes.length} 字节');
  }
  if (name.endsWith('.webp')) {
    final ok = bytes.length >= 12 &&
        String.fromCharCodes(bytes.take(4)) == 'RIFF' &&
        String.fromCharCodes(bytes.sublist(8, 12)) == 'WEBP';
    if (!ok) issues.add('不是 WebP 文件（头部不是 RIFF/WEBP）');
  } else if (name.endsWith('.svg')) {
    if (!utf8.decode(bytes, allowMalformed: true).contains('<svg')) {
      issues.add('不是 SVG 文件（缺少 <svg 根元素）');
    }
  }
  return issues;
}
