// 概念动画脚本数据模型与加载（CH-29-a～g 脚本 → CH-60-a 实现；CH-69-c 起脚本放册目录数据）。
// 数据：assets/<版本>/<册>/chinese-concept-animations.json；画面内不放字，汉字/拼音由界面叠加（0043、art-spec）。
library;

import 'dart:convert';

import 'package:flutter/foundation.dart' show FlutterError;
import 'package:flutter/services.dart';

import 'asset_paths.dart';

/// 一个分镜。
class AnimShot {
  const AnimShot(
    this.name,
    this.seconds,
    this.scene,
    this.overlay,
    this.caption,
  );

  factory AnimShot.fromJson(Map<String, dynamic> j) => AnimShot(
    j['name'] as String,
    j['seconds'] as int,
    j['scene'] as String,
    j['overlay'] as String,
    j['caption'] as String,
  );

  /// 状态名：S0…Sn、END。
  final String name;
  final int seconds;

  /// 画面内容（动作描述）。
  final String scene;

  /// 界面叠加内容（汉字、拼音、题干）。
  final String overlay;

  /// 小芽台词字幕。
  final String caption;
}

/// 一段概念动画。
class ConceptAnimation {
  const ConceptAnimation(this.step, this.title, this.shots);

  factory ConceptAnimation.fromJson(Map<String, dynamic> j) =>
      ConceptAnimation(j['step'] as String, j['title'] as String, [
        for (final s in j['shots'] as List)
          AnimShot.fromJson(s as Map<String, dynamic>),
      ]);

  /// 对应单元步骤键（与 chineseSteps 一致）。
  final String step;
  final String title;
  final List<AnimShot> shots;

  int get totalSeconds => shots.fold(0, (a, s) => a + s.seconds);
}

/// 读取一册的概念动画脚本；先带包前缀（hub 依赖引用），再不带。
Future<List<ConceptAnimation>> loadConceptAnimations([
  AssetBundle? bundle,
  String edition = defaultChineseEdition,
  String volume = defaultChineseVolume,
]) async {
  final b = bundle ?? rootBundle;
  Object? lastError;
  for (final key in chineseAssetKeys(
    'chinese-concept-animations.json',
    edition: edition,
    volume: volume,
  )) {
    try {
      final j = jsonDecode(await b.loadString(key)) as Map<String, dynamic>;
      return [
        for (final a in j['animations'] as List)
          ConceptAnimation.fromJson(a as Map<String, dynamic>),
      ];
    } on FlutterError catch (e) {
      lastError = e;
    }
  }
  throw lastError!;
}

ConceptAnimation? conceptAnimationFor(
  List<ConceptAnimation> animations,
  String step,
) {
  for (final a in animations) {
    if (a.step == step) return a;
  }
  return null;
}
