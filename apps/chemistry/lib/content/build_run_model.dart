import 'dart:convert';

import 'package:flutter/services.dart' show AssetBundle;
import 'package:shared/game_kit/game_kit.dart';

import 'build_loader.dart';
import 'chemistry_edition.dart';

/// C-R4 搭建「试运行」反馈的数据与判定（纯 Dart）。
/// 运行反馈独立于搭建题数据，不改 [BuildQuestion] 与共通题目模型。
String get buildRunAssetPath =>
    chemistryAssetPath('data/chemistry_build_run.json');

/// 通用现象库：新课优先复用已有 key，缺 key 才新增一个动画（RunStage 里加一支）。
const Set<String> kRunSceneKeys = {
  'bubbles', // 气泡平稳冒出
  'gas_leak', // 气体从漏口跑掉
  'gas_miss', // 气体没被收集住
  'water_clear', // 水变清
  'water_cloudy', // 水仍浑浊
  'liquid_bypass', // 液体绕过滤纸
  'liquid_spill', // 液体溅到外面
  'water_backflow', // 冷凝水倒流（只示意）
  'still', // 没有现象
};

class RunScene {
  const RunScene({required this.sceneKey, required this.caption});
  final String sceneKey;
  final String caption;
}

class FailReason {
  const FailReason({
    required this.slotId,
    required this.sceneKey,
    required this.message,
    this.wrongPartId,
  });
  final String slotId;

  /// null 表示该槽位放了任何不对的部件（含空着）都适用。
  final String? wrongPartId;
  final String sceneKey;
  final String message;
}

class BuildRunSpec {
  const BuildRunSpec({
    required this.buildKey,
    required this.ok,
    required this.failReasons,
  });

  /// 搭建题标题第一个词（如 B2-1）。题目 id 在不同文件中有重复，不能作键。
  final String buildKey;
  final RunScene ok;
  final List<FailReason> failReasons;
}

/// 题目对应的运行数据键（标题第一个词）。
String buildRunKey(BuildQuestion q) => q.title.split(' ').first;

class RunOutcome {
  const RunOutcome({
    required this.ok,
    required this.scene,
    required this.reasons,
    required this.wrongSlots,
  });
  final bool ok;

  /// 主场景：成功时为 ok；失败时为第一条原因的场景，无匹配原因时为 still。
  final RunScene scene;
  final List<FailReason> reasons;

  /// 装错或空着的槽位（用于高亮）。
  final Set<String> wrongSlots;
}

Map<String, BuildRunSpec> parseBuildRunSpecs(String raw) {
  final Object? root;
  try {
    root = jsonDecode(raw);
  } on FormatException catch (e) {
    throw FormatException('运行数据不是合法 JSON：${e.message}');
  }
  if (root is! Map || root['runs'] is! List) {
    throw const FormatException('运行数据缺少 runs');
  }
  final out = <String, BuildRunSpec>{};
  for (final r in root['runs'] as List) {
    if (r is! Map) throw const FormatException('run 项须为对象');
    final key = _str(r, 'buildKey');
    if (out.containsKey(key)) throw FormatException('buildKey 重复：$key');
    final ok = r['ok'];
    if (ok is! Map) throw FormatException('$key 缺少 ok');
    final okScene = RunScene(
      sceneKey: _scene(ok, key),
      caption: _str(ok, 'caption'),
    );
    final fails = r['failReasons'];
    if (fails is! List || fails.isEmpty) {
      throw FormatException('$key 须至少有一条 failReasons');
    }
    final reasons = <FailReason>[];
    for (final f in fails) {
      if (f is! Map) throw FormatException('$key failReasons 项须为对象');
      reasons.add(
        FailReason(
          slotId: _str(f, 'slotId'),
          wrongPartId: f['wrongPartId'] as String?,
          sceneKey: _scene(f, key),
          message: _str(f, 'message'),
        ),
      );
    }
    out[key] = BuildRunSpec(buildKey: key, ok: okScene, failReasons: reasons);
  }
  return out;
}

String _str(Map m, String k) {
  final v = m[k];
  if (v is! String || v.trim().isEmpty) throw FormatException('缺少字段 $k');
  return v;
}

String _scene(Map m, String key) {
  final s = _str(m, 'sceneKey');
  if (!kRunSceneKeys.contains(s)) {
    throw FormatException('$key 使用了场景库里没有的 sceneKey：$s');
  }
  return s;
}

/// 与搭建题交叉校验：每条 failReason 的槽位与部件都真实存在，
/// 且「错误部件」不是该槽位的正解。
void validateRunSpec(BuildQuestion q, BuildRunSpec spec) {
  final slotIds = {for (final s in q.slots) s.id};
  final partIds = {for (final p in q.parts) p.id};
  for (final f in spec.failReasons) {
    if (!slotIds.contains(f.slotId)) {
      throw FormatException('${spec.buildKey} 的 failReason 槽位不存在：${f.slotId}');
    }
    final w = f.wrongPartId;
    if (w != null) {
      if (!partIds.contains(w)) {
        throw FormatException('${spec.buildKey} 的 wrongPartId 不存在：$w');
      }
      if (q.solution[f.slotId] == w) {
        throw FormatException('${spec.buildKey} 的 wrongPartId 是正解：$w');
      }
    }
  }
}

/// 把装配结果转成试运行结果。装对（每个槽位都等于正解）出 ok 场景；
/// 否则列出所有匹配的原因。未匹配到原因时只给「没有现象」，不泄露答案。
RunOutcome resolveRun(BuildQuestion q, Placements placed, BuildRunSpec spec) {
  final wrong = <String>{
    for (final e in q.solution.entries)
      if (placed[e.key] != e.value) e.key,
  };
  if (wrong.isEmpty) {
    return RunOutcome(
      ok: true,
      scene: spec.ok,
      reasons: const [],
      wrongSlots: const {},
    );
  }
  final matched = [
    for (final f in spec.failReasons)
      if (wrong.contains(f.slotId) &&
          (f.wrongPartId == null || placed[f.slotId] == f.wrongPartId))
        f,
  ];
  // 针对具体错件的原因优先；「任何不对（含空着）」的通用原因只在该槽没有具体原因时出。
  final specific = {
    for (final f in matched)
      if (f.wrongPartId != null) f.slotId,
  };
  final reasons = [
    for (final f in matched)
      if (f.wrongPartId != null || !specific.contains(f.slotId)) f,
  ];
  final first = reasons.isEmpty
      ? const RunScene(sceneKey: 'still', caption: '装置没有出现预期的现象，再检查一下各部分。')
      : RunScene(
          sceneKey: reasons.first.sceneKey,
          caption: reasons.first.message,
        );
  return RunOutcome(
    ok: false,
    scene: first,
    reasons: reasons,
    wrongSlots: wrong,
  );
}

Future<Map<String, BuildRunSpec>> loadBuildRunSpecs(AssetBundle bundle) async =>
    parseBuildRunSpecs(await bundle.loadString(buildRunAssetPath));
