// 数学经验与等级（#191，总监定稿 2026-11-29）。
//
// 经验来自 1★、2★ 掌握草稿（见 mastery/mastery_rules.dart）；
// 同一 (知识点, 级别) 只给一次，防止重复刷等级。
// 数值（每个掌握的经验、每级所需经验）为后台配置占位值，待调。
import '../mastery/mastery_rules.dart';
import '../mastery/mastery_tracker.dart';

/// 占位配置：待后台配置接管，代码中不作为定稿数值。
class XpConfig {
  const XpConfig({this.xpPerMastery = 10, this.xpPerLevel = 30});

  /// 每个新达到的掌握（知识点 × 级别）给予的经验。
  final int xpPerMastery;

  /// 每级所需经验（线性占位曲线）。
  final int xpPerLevel;

  /// 某级别的经验：2★ 为 1★ 的 1.5 倍（MA-18 第二节第 6 条），
  /// 3★ 为 1★ 的 2 倍（小事，随 MA-34 写入配置），1★ 为基础值。
  int xpFor(int masteryLevel) => switch (masteryLevel) {
        2 => xpPerMastery * 3 ~/ 2,
        3 => xpPerMastery * 2,
        _ => xpPerMastery,
      };
}

class XpLedger {
  XpLedger({this.config = const XpConfig()});

  /// 从持久化进度恢复（MA-12-a）。
  XpLedger.restore({
    this.config = const XpConfig(),
    required int xp,
    required Iterable<String> awarded,
    // ignore: prefer_initializing_formals
  }) : _xp = xp {
    _awarded.addAll(awarded);
  }

  /// 已发放的 (知识点|级别) 键，供持久化。
  Set<String> get awardedKeys => Set.unmodifiable(_awarded);

  final XpConfig config;
  final Set<String> _awarded = {};
  int _xp = 0;

  int get xp => _xp;

  /// 等级从 1 开始。
  int get level => 1 + _xp ~/ config.xpPerLevel;

  /// 按草稿发放经验，返回本次新增的经验。
  /// 规则未声明发放经验、或同一 (知识点, 级别) 已发放的草稿不计。
  int award(List<MasteryDraft> drafts) {
    var gained = 0;
    for (final d in drafts) {
      final grants =
          mathMasteryRules.any((r) => r.level == d.level && r.grantsExperience) ||
              (d.level == mathLevel3Rule.level &&
                  mathLevel3Rule.grantsExperience);
      if (!grants) continue;
      if (!_awarded.add('${d.knowledgePointId}|${d.level}')) continue;
      gained += config.xpFor(d.level);
    }
    _xp += gained;
    return gained;
  }
}
