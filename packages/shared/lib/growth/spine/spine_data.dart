/// 成长主线数据表（S-63-a）。依据 docs/architecture/shared/growth-spine.md §3–§8。
///
/// 全部是只读数据模型；规则表只引用 id，不含学生信息。
library spine_data;

import 'dart:convert';

/// 表格式不合法。
class SpineFormatException extends FormatException {
  SpineFormatException(String message) : super(message);
}

T _req<T>(Map<String, Object?> m, String key) {
  final v = m[key];
  if (v is! T) {
    throw SpineFormatException('$key 缺失或类型不对（期望 $T）');
  }
  return v;
}

List<Map<String, Object?>> _list(Map<String, Object?> m, String key, {bool optional = false}) {
  final v = m[key];
  if (v == null && optional) return const [];
  if (v is! List) throw SpineFormatException('$key 须为数组');
  return [
    for (final e in v)
      if (e is Map) e.cast<String, Object?>() else throw SpineFormatException('$key 的元素须为对象'),
  ];
}

Map<String, Object?> decodeSpineJson(String source) {
  final v = jsonDecode(source);
  if (v is! Map) throw SpineFormatException('顶层须为对象');
  return v.cast<String, Object?>();
}

// ───────────────────────── 称号与册表（§6.2）─────────────────────────

class RankTitle {
  const RankTitle({
    required this.titleId,
    required this.order,
    required this.name,
    required this.stage,
    required this.academy,
    required this.powerPerSegment,
    this.reserved = false,
  });

  factory RankTitle.fromJson(Map<String, Object?> j) => RankTitle(
        titleId: _req<String>(j, 'titleId'),
        order: _req<int>(j, 'order'),
        name: _req<String>(j, 'name'),
        stage: _req<String>(j, 'stage'),
        academy: _req<String>(j, 'academy'),
        powerPerSegment: _req<int>(j, 'powerPerSegment'),
        reserved: j['reserved'] == true,
      );

  final String titleId;
  final int order;
  final String name;
  final String stage;
  final String academy;
  final int powerPerSegment;

  /// 预留称号：没有任何册时界面不显示。
  final bool reserved;
}

class VolumeEntry {
  const VolumeEntry({
    required this.volumeId,
    required this.subject,
    required this.titleId,
    required this.finishSegments,
    required this.unitGains,
    required this.finishBonus,
  });

  factory VolumeEntry.fromJson(Map<String, Object?> j) {
    final gains = <String, int>{};
    _req<Map>(j, 'unitGains').forEach((k, v) {
      if (v is! int) throw SpineFormatException('unitGains.$k 须为整数');
      gains[k as String] = v;
    });
    return VolumeEntry(
      volumeId: _req<String>(j, 'volumeId'),
      subject: _req<String>(j, 'subject'),
      titleId: _req<String>(j, 'titleId'),
      finishSegments: _req<int>(j, 'finishSegments'),
      unitGains: gains,
      finishBonus: _req<int>(j, 'finishBonus'),
    );
  }

  final String volumeId;
  final String subject; // SubjectCode.wireName
  final String titleId;
  final int finishSegments;
  final Map<String, int> unitGains;
  final int finishBonus;

  int get unitGainTotal => unitGains.values.fold(0, (a, b) => a + b);

  /// 本册功力总额（修为条的 total）。
  int get totalPower => unitGainTotal + finishBonus;
}

class OverallRank {
  const OverallRank(this.titleId, this.minTotalSegments);
  final String titleId;
  final int minTotalSegments;
}

class RankLadder {
  RankLadder({required this.titles, required this.volumes, this.overall = const []});

  factory RankLadder.fromJson(Map<String, Object?> j) {
    final ov = j['overall'];
    return RankLadder(
      titles: _list(j, 'titles').map(RankTitle.fromJson).toList(),
      volumes: _list(j, 'volumes', optional: true).map(VolumeEntry.fromJson).toList(),
      overall: ov is Map
          ? _list(ov.cast<String, Object?>(), 'ranks')
              .map((r) => OverallRank(_req<String>(r, 'titleId'), _req<int>(r, 'minTotalSegments')))
              .toList()
          : const [],
    );
  }

  factory RankLadder.fromJsonString(String s) => RankLadder.fromJson(decodeSpineJson(s));

  final List<RankTitle> titles;
  final List<VolumeEntry> volumes;

  /// 五科综合表（§6.6 选项 C），按 minTotalSegments 递增。
  final List<OverallRank> overall;

  RankTitle? title(String titleId) {
    for (final t in titles) {
      if (t.titleId == titleId) return t;
    }
    return null;
  }

  VolumeEntry? volume(String volumeId) {
    for (final v in volumes) {
      if (v.volumeId == volumeId) return v;
    }
    return null;
  }

  /// 某科内含该单元的册。
  VolumeEntry? volumeOfUnit(String subject, String unitId) {
    for (final v in volumes) {
      if (v.subject == subject && v.unitGains.containsKey(unitId)) return v;
    }
    return null;
  }
}

// ───────────────────────── 装备/能力/解锁（§4）─────────────────────────

class GearTier {
  const GearTier(this.level, this.name, this.art);
  final int level;
  final String name;
  final String art;
}

class GearEntry {
  const GearEntry({
    required this.gearId,
    required this.knowledgePointId,
    required this.kind,
    required this.tiers,
    this.slot,
  });

  factory GearEntry.fromJson(Map<String, Object?> j) => GearEntry(
        gearId: _req<String>(j, 'gearId'),
        knowledgePointId: _req<String>(j, 'knowledgePointId'),
        kind: _req<String>(j, 'kind'),
        slot: j['slot'] as String?,
        tiers: _list(j, 'tiers')
            .map((t) => GearTier(_req<int>(t, 'level'), _req<String>(t, 'name'), (t['art'] as String?) ?? ''))
            .toList()
          ..sort((a, b) => a.level.compareTo(b.level)),
      );

  final String gearId;
  final String knowledgePointId;
  final String kind; // gear | move
  final String? slot;
  final List<GearTier> tiers;

  /// 事件 level 对应的已声明最高档位；没有可发的档位返回 null。
  GearTier? tierFor(int level) {
    GearTier? best;
    for (final t in tiers) {
      if (t.level <= level) best = t;
    }
    return best;
  }
}

class GearTable {
  const GearTable(this.gear);
  factory GearTable.fromJson(Map<String, Object?> j) =>
      GearTable(_list(j, 'gear').map(GearEntry.fromJson).toList());
  final List<GearEntry> gear;
}

class AbilityRequirement {
  const AbilityRequirement(this.gearId, this.minLevel);
  final String gearId;
  final int minLevel;
}

class AbilityEntry {
  const AbilityEntry({required this.abilityId, required this.name, required this.requires, required this.all});

  factory AbilityEntry.fromJson(Map<String, Object?> j) {
    final mode = (j['mode'] as String?) ?? 'all';
    if (mode != 'all' && mode != 'any') throw SpineFormatException('mode 只能是 all 或 any：$mode');
    return AbilityEntry(
      abilityId: _req<String>(j, 'abilityId'),
      name: (j['name'] as String?) ?? '',
      all: mode == 'all',
      requires: _list(j, 'requires')
          .map((r) => AbilityRequirement(_req<String>(r, 'gearId'), (r['minLevel'] as int?) ?? 1))
          .toList(),
    );
  }

  final String abilityId;
  final String name;
  final List<AbilityRequirement> requires;
  final bool all;

  /// [levels]：gearId → 已得最高档位 level。读时计算，不单独存。
  bool satisfiedBy(Map<String, int> levels) {
    if (requires.isEmpty) return false;
    bool ok(AbilityRequirement r) => (levels[r.gearId] ?? 0) >= r.minLevel;
    return all ? requires.every(ok) : requires.any(ok);
  }
}

class AbilityTable {
  const AbilityTable(this.abilities);
  factory AbilityTable.fromJson(Map<String, Object?> j) =>
      AbilityTable(_list(j, 'abilities').map(AbilityEntry.fromJson).toList());
  final List<AbilityEntry> abilities;
}

class UnlockEntry {
  const UnlockEntry({
    required this.unlockId,
    required this.kind,
    required this.target,
    required this.requiresAbilities,
    this.requiresTitleId,
    this.requiresMinSegments = 0,
  });

  factory UnlockEntry.fromJson(Map<String, Object?> j) {
    final rr = j['requiresRank'];
    String? titleId;
    var minSeg = 0;
    if (rr is Map) {
      titleId = rr['titleId'] as String?;
      minSeg = (rr['minSegments'] as int?) ?? 1;
    }
    return UnlockEntry(
      unlockId: _req<String>(j, 'unlockId'),
      kind: _req<String>(j, 'kind'),
      target: _req<String>(j, 'target'),
      requiresAbilities: ((j['requiresAbilities'] as List?) ?? const []).cast<String>(),
      requiresTitleId: titleId,
      requiresMinSegments: minSeg,
    );
  }

  final String unlockId;
  final String kind; // game | stage | mode
  final String target;
  final List<String> requiresAbilities;
  final String? requiresTitleId;
  final int requiresMinSegments;
}

class UnlockTable {
  const UnlockTable(this.unlocks);
  factory UnlockTable.fromJson(Map<String, Object?> j) =>
      UnlockTable(_list(j, 'unlocks').map(UnlockEntry.fromJson).toList());
  final List<UnlockEntry> unlocks;
}

// ───────────────────────── 考场规则（§5.2）─────────────────────────

class UnitExamRule {
  const UnitExamRule({required this.perKp, required this.minTotal, required this.passRatio});
  final int perKp;
  final int minTotal;
  final double passRatio;
}

class VolumeFinalRule {
  const VolumeFinalRule({
    required this.total,
    required this.minPerKp,
    required this.passRatio,
    required this.requiresAllUnitExams,
  });
  final int total;
  final int minPerKp;
  final double passRatio;
  final bool requiresAllUnitExams;
}

/// 过关判定：`correct >= ceil(total × passRatio)`。
/// 容忍浮点误差（10 × 0.7 在 double 里略大于 7，不得因此多要一题）。
bool examPassed({required int correct, required int total, required double passRatio}) {
  if (total <= 0) return false;
  final need = (total * passRatio - 1e-9).ceil();
  return correct >= need;
}

class ExamRules {
  const ExamRules({required this.unitDefault, required this.unitOverrides, required this.volumeFinal});

  factory ExamRules.fromJson(Map<String, Object?> j) {
    final u = _req<Map>(j, 'unitExam').cast<String, Object?>();
    final d = _req<Map>(u, 'default').cast<String, Object?>();
    final v = _req<Map>(j, 'volumeFinal').cast<String, Object?>();
    final ov = (u['overrides'] as Map?)?.cast<String, Object?>() ?? const <String, Object?>{};
    UnitExamRule parseUnit(Map<String, Object?> m, UnitExamRule? base) => UnitExamRule(
          perKp: (m['perKp'] as int?) ?? base?.perKp ?? 1,
          minTotal: (m['minTotal'] as int?) ?? base?.minTotal ?? 1,
          passRatio: ((m['passRatio'] as num?) ?? base?.passRatio ?? 0.67).toDouble(),
        );
    final base = parseUnit(d, null);
    return ExamRules(
      unitDefault: base,
      unitOverrides: {
        for (final e in ov.entries) e.key: parseUnit((e.value as Map).cast<String, Object?>(), base),
      },
      volumeFinal: VolumeFinalRule(
        total: _req<int>(v, 'total'),
        minPerKp: (v['minPerKp'] as int?) ?? 1,
        passRatio: _req<num>(v, 'passRatio').toDouble(),
        requiresAllUnitExams: (v['requiresUnitExams'] ?? 'all') == 'all',
      ),
    );
  }

  final UnitExamRule unitDefault;
  final Map<String, UnitExamRule> unitOverrides;
  final VolumeFinalRule volumeFinal;

  UnitExamRule unitRule(String unitId) => unitOverrides[unitId] ?? unitDefault;
}

// ───────────────────────── 古籍页（§7.1）─────────────────────────

class CodexPage {
  const CodexPage({
    required this.pageId,
    required this.unitId,
    required this.title,
    required this.summary,
    required this.kps,
  });
  final String pageId;
  final String unitId;
  final String title;
  final List<String> summary;
  final List<String> kps;
}

class CodexPages {
  const CodexPages({required this.bookId, required this.bookTitle, required this.pages});

  factory CodexPages.fromJson(Map<String, Object?> j) {
    final book = _req<Map>(j, 'book').cast<String, Object?>();
    return CodexPages(
      bookId: _req<String>(book, 'bookId'),
      bookTitle: _req<String>(book, 'title'),
      pages: _list(j, 'pages')
          .map((p) => CodexPage(
                pageId: _req<String>(p, 'pageId'),
                unitId: _req<String>(p, 'unitId'),
                title: _req<String>(p, 'title'),
                summary: ((p['summary'] as List?) ?? const []).cast<String>(),
                kps: ((p['kps'] as List?) ?? const []).cast<String>(),
              ))
          .toList(),
    );
  }

  final String bookId;
  final String bookTitle;
  final List<CodexPage> pages;

  CodexPage? pageOfUnit(String unitId) {
    for (final p in pages) {
      if (p.unitId == unitId) return p;
    }
    return null;
  }
}

// ───────────────────────── 束带表（§8.1）─────────────────────────

class Belt {
  const Belt({required this.titleId, required this.material, required this.ramp});
  final String titleId;
  final String material;
  final List<String> ramp;
}

/// 第 n 段束带的取色与细纹数。
class BeltStyle {
  const BeltStyle(this.color, this.stripes);
  final String color;
  final int stripes;
}

class BeltTable {
  const BeltTable(this.belts);
  factory BeltTable.fromJson(Map<String, Object?> j) => BeltTable(_list(j, 'belts')
      .map((b) => Belt(
            titleId: _req<String>(b, 'titleId'),
            material: _req<String>(b, 'material'),
            ramp: _req<List>(b, 'ramp').cast<String>(),
          ))
      .toList());

  final List<Belt> belts;

  Belt? beltOf(String titleId) {
    for (final b in belts) {
      if (b.titleId == titleId) return b;
    }
    return null;
  }

  /// 第 [n] 段（≥1）的束带：`ramp[min(n,len)-1]`，超出后沿用最后一色并加 `⌊(n-len)/len⌋` 道细纹。
  BeltStyle? style(String titleId, int n) {
    final b = beltOf(titleId);
    if (b == null || b.ramp.isEmpty || n < 1) return null;
    final len = b.ramp.length;
    final color = b.ramp[(n < len ? n : len) - 1];
    final stripes = n > len ? (n - len) ~/ len : 0;
    return BeltStyle(color, stripes);
  }
}

// ───────────────────────── 一册的各科表合集 ─────────────────────────

/// 某科某册的数据合集（装备、能力、解锁、考场、古籍）。
class VolumeData {
  const VolumeData({
    required this.volumeId,
    required this.subject,
    required this.gear,
    required this.abilities,
    required this.unlocks,
    required this.exam,
    required this.codex,
  });

  factory VolumeData.fromJson({
    required Map<String, Object?> gear,
    required Map<String, Object?> abilities,
    required Map<String, Object?> unlocks,
    required Map<String, Object?> exam,
    required Map<String, Object?> codex,
  }) {
    final subject = _req<String>(gear, 'subject');
    final volumeId = '$subject.${_req<String>(gear, 'edition')}.${_req<String>(gear, 'volume')}';
    return VolumeData(
      volumeId: volumeId,
      subject: subject,
      gear: GearTable.fromJson(gear),
      abilities: AbilityTable.fromJson(abilities),
      unlocks: UnlockTable.fromJson(unlocks),
      exam: ExamRules.fromJson(exam),
      codex: CodexPages.fromJson(codex),
    );
  }

  final String volumeId;
  final String subject;
  final GearTable gear;
  final AbilityTable abilities;
  final UnlockTable unlocks;
  final ExamRules exam;
  final CodexPages codex;
}
