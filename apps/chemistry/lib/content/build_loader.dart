import 'dart:convert';

import 'package:flutter/services.dart' show AssetBundle;
import 'package:shared/game_kit/game_kit.dart';

import 'chemistry_edition.dart';

/// F-01 拖拽搭建题目的数据加载与适配（0024 数据化；设计 chemistry-f01-dragbuild-design.md）。
String get unit2BuildAssetPath =>
    chemistryAssetPath('data/chemistry_unit2_build.json');

/// CX-01 第 4、5 单元搭建题（X4-4 净水器、X5-1 供氧器）。
String get unit45BuildAssetPath =>
    chemistryAssetPath('data/chemistry_unit4_5_build.json');

/// 一道搭建题（已校验）。
class BuildQuestion {
  const BuildQuestion({
    required this.id,
    required this.knowledgePointId,
    required this.level,
    required this.title,
    required this.safety,
    required this.slots,
    required this.parts,
    required this.solution,
    required this.ordered,
    required this.critical,
    required this.lockCorrect,
    required this.shuffleSeed,
    required this.explain,
    required this.criticalTip,
  });

  final String id;
  final String knowledgePointId;
  final int level;
  final String title;
  final String safety;
  final List<DragSlot> slots;
  final List<DragPart> parts;
  final Map<String, String> solution;
  final bool ordered;
  final List<String> critical;
  final bool lockCorrect;
  final int shuffleSeed;
  final String explain;
  final String criticalTip;

  /// 转为框架配置。
  DragBuildConfig toConfig({
    required AnswerReporter onAnswer,
    BuildResultReporter? onResult,
  }) => DragBuildConfig(
    onAnswer: onAnswer,
    onResult: onResult,
    id: id,
    slots: slots,
    parts: parts,
    solution: solution,
    ordered: ordered,
    critical: critical,
    lockCorrect: lockCorrect,
    shuffleSeed: shuffleSeed,
  );
}

final RegExp _dosage = RegExp(r'\d\s*(mL|ml|g|克|毫升)');

/// 解析并校验。数据不合法时抛 FormatException。
List<BuildQuestion> parseBuildQuestions(String raw) {
  final root = jsonDecode(raw) as Map<String, dynamic>;
  final tips = (root['criticalTips'] as Map<String, dynamic>? ?? {});
  final out = <BuildQuestion>[];
  for (final b in root['builds'] as List<dynamic>) {
    final m = b as Map<String, dynamic>;
    final id = m['id'] as String;
    final opt = m['options'] as Map<String, dynamic>;
    final extra = m['extra'] as Map<String, dynamic>;
    final slots = [
      for (final s in opt['slots'] as List<dynamic>)
        DragSlot(
          id: s['id'] as String,
          acceptsKind: {
            for (final k in s['acceptsKind'] as List<dynamic>) k as String,
          },
          x: (s['x'] as num).toDouble(),
          y: (s['y'] as num).toDouble(),
          w: (s['w'] as num?)?.toDouble(),
          h: (s['h'] as num?)?.toDouble(),
        ),
    ];
    final parts = [
      for (final p in opt['parts'] as List<dynamic>)
        DragPart(
          id: p['id'] as String,
          kind: p['kind'] as String,
          label: p['label'] as String,
          hint: p['hint'] as String?,
        ),
    ];
    for (final p in parts) {
      if (_dosage.hasMatch(p.label ?? '')) {
        throw FormatException('$id 部件标签含剂量：${p.label}');
      }
    }
    final solution = Map<String, String>.from(
      (m['answer'] as Map<String, dynamic>)['placements'] as Map,
    );
    final safety = (m['safety'] as String?) ?? '';
    final critical = [
      for (final c in extra['critical'] as List<dynamic>) c as String,
    ];
    if ((m['title'] as String).contains('加热') && safety.isEmpty) {
      throw FormatException('$id 加热类题须有 safety');
    }
    if (slots.isEmpty || slots.length > 12) {
      throw FormatException('$id 槽位数须在 1–12');
    }
    if (parts.length < slots.length) {
      throw FormatException('$id 部件数少于槽位数');
    }
    final partById = {for (final p in parts) p.id: p};
    final slotById = {for (final s in slots) s.id: s};
    for (final e in solution.entries) {
      final slot = slotById[e.key];
      final part = partById[e.value];
      if (slot == null || part == null) {
        throw FormatException('$id solution 引用了不存在的槽位或部件');
      }
      if (!slot.acceptsKind.contains(part.kind)) {
        throw FormatException('$id solution 的部件类别与槽位不兼容');
      }
    }
    if (parts.any((p) => p.kind == 'heater') && safety.isEmpty) {
      throw FormatException('$id 含加热仪器须有 safety');
    }
    if (!slots.map((s) => s.id).toSet().containsAll(critical)) {
      throw FormatException('$id critical 含未知槽位');
    }
    out.add(
      BuildQuestion(
        id: id,
        knowledgePointId: m['knowledgePointId'] as String,
        level: m['level'] as int,
        title: m['title'] as String,
        safety: safety,
        slots: slots,
        parts: parts,
        solution: solution,
        ordered: extra['ordered'] as bool? ?? false,
        critical: critical,
        lockCorrect: extra['lockCorrect'] as bool? ?? false,
        shuffleSeed: extra['shuffleSeed'] as int? ?? 0,
        explain: m['explain'] as String,
        criticalTip: tips[id] as String? ?? '',
      ),
    );
  }
  return out;
}

Future<List<BuildQuestion>> loadUnit2Builds(AssetBundle bundle) async =>
    parseBuildQuestions(await bundle.loadString(unit2BuildAssetPath));

/// CX-01：第 4 单元拖拽搭建（X4-1 过滤装置、X4-4 自制净水器）。
String get unit4BuildAssetPath =>
    chemistryAssetPath('data/chemistry_unit4_build.json');

Future<List<BuildQuestion>> loadUnit4Builds(AssetBundle bundle) async =>
    parseBuildQuestions(await bundle.loadString(unit4BuildAssetPath));

Future<List<BuildQuestion>> loadUnit45Builds(AssetBundle bundle) async =>
    parseBuildQuestions(await bundle.loadString(unit45BuildAssetPath));

String get moreBuildAssetPath =>
    chemistryAssetPath('data/chemistry_more_build.json');

/// 其余单元（B4-4、B6-1）搭建题（CX-01）。
Future<List<BuildQuestion>> loadMoreBuilds(AssetBundle bundle) async =>
    parseBuildQuestions(await bundle.loadString(moreBuildAssetPath));
