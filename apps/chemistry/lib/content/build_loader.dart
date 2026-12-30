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
/// 搭分子题的目标：常驻在台面上让学生一眼看到要搭什么。
class MoleculeTarget {
  const MoleculeTarget({
    required this.name,
    required this.formula,
    required this.atoms,
  });
  final String name;
  final String formula;
  final Map<String, int> atoms;
}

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
    this.partAtoms = const {},
    this.target,
  });

  final String id;
  final String knowledgePointId;
  final int level;
  final String title;

  /// 展示用标题：去掉开头的内部编号（如 B2-1）；title 本身仍作键与举报目标。
  String get displayTitle =>
      title.replaceFirst(RegExp(r'^[A-Z]+\d+(-\d+)*\s+'), '');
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

  /// 搭分子类题：每个零件代表的原子（元素符号 → 个数），用于画出搭出的粒子。
  final Map<String, Map<String, int>> partAtoms;

  /// 搭分子类题的目标分子（名称、化学式、原子构成）；其余题为 null。
  final MoleculeTarget? target;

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
    // C-IN-87：红绿只按「该槽的正确答案」判，与放置先后无关。
    ordered: false,
    critical: critical,
    lockCorrect: lockCorrect,
    shuffleSeed: shuffleSeed,
  );
}

/// C-IN-81 ①：数据里槽位坐标是 0–1 的比例，共通 DragBuildView 按像素摆放，
/// 不换算则 4 个槽全塌在左上角同一点。装配板按 [kBuildBoardW]×[kBuildBoardH] 像素换算；
/// 大于 1 的值视为已是像素，原样使用。
const double kBuildBoardW = 360;
const double kBuildBoardH = 380;
const double kSlotMinW = 156;
const double kSlotMinH = 100;

double slotPx(double v, double board) => v <= 1 ? v * board : v;

double _slotSize(double? v, double board, double min) {
  if (v == null) return min;
  final px = slotPx(v, board);
  return px < min ? min : px;
}

/// C-IN-88：槽放大后（文字横排完整）若互相重叠或超出装配板，改按 3 列网格摆放。
List<DragSlot> _fitSlots(List<DragSlot> raw) {
  var bad = false;
  for (var i = 0; i < raw.length && !bad; i++) {
    final a = raw[i];
    if (a.x! + a.w! > kBuildBoardW + 1 || a.y! + a.h! > kBuildBoardH + 1) {
      bad = true;
    }
    for (var j = i + 1; j < raw.length && !bad; j++) {
      final b = raw[j];
      bad =
          a.x! < b.x! + b.w! &&
          b.x! < a.x! + a.w! &&
          a.y! < b.y! + b.h! &&
          b.y! < a.y! + a.h!;
    }
  }
  if (!bad) return raw;
  const cols = 2; // 槽放大后一行 2 个，文字完整不被截断
  return [
    for (final (i, s) in raw.indexed)
      DragSlot(
        id: s.id,
        label: s.label,
        acceptsKind: s.acceptsKind,
        x: (i % cols) * kSlotMinW,
        y: (i ~/ cols) * (kSlotMinH + 8),
        w: kSlotMinW,
        h: kSlotMinH,
      ),
  ];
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
    final slots = _fitSlots([
      for (final (i, s) in (opt['slots'] as List<dynamic>).indexed)
        DragSlot(
          id: s['id'] as String,
          // 空槽显示「第 N 处」，与试运行反馈里的槽名一致。
          label: (s['label'] as String?) ?? '第 ${i + 1} 处',
          acceptsKind: {
            for (final k in s['acceptsKind'] as List<dynamic>) k as String,
          },
          x: slotPx((s['x'] as num).toDouble(), kBuildBoardW),
          y: slotPx((s['y'] as num).toDouble(), kBuildBoardH),
          w: _slotSize((s['w'] as num?)?.toDouble(), kBuildBoardW, kSlotMinW),
          h: _slotSize((s['h'] as num?)?.toDouble(), kBuildBoardH, kSlotMinH),
        ),
    ]);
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
        partAtoms: {
          for (final p in opt['parts'] as List<dynamic>)
            if (p['atoms'] is Map)
              p['id'] as String: {
                for (final e in (p['atoms'] as Map).entries)
                  e.key as String: (e.value as num).toInt(),
              },
        },
        target: extra['target'] is Map
            ? MoleculeTarget(
                name: (extra['target'] as Map)['name'] as String,
                formula: (extra['target'] as Map)['formula'] as String,
                atoms: {
                  for (final e
                      in ((extra['target'] as Map)['atoms'] as Map).entries)
                    e.key as String: (e.value as num).toInt(),
                },
              )
            : null,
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
