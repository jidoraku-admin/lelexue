/// Boss 护盾与攻击回合（WBS 12.3b，英语-110）。
///
/// 依据 docs/product/english-game-design.md §7.1：
/// - 攻击回合：Boss 每答 N 题发动一次攻击（小学 5 题，初中、高中 4 题，
///   小学更长）；攻击前一题 [BossBattle.charging] 为真，用于蓄力动画。
///   攻击只是视听表现，不扣玩家任何东西、不影响计分。
/// - 护盾回合：Boss 进入阶段 2、3 时升起护盾，护盾期间的题为"关键题"，
///   答对即破盾；答错护盾保留，下一题仍是关键题。
/// - 关键题与普通题同样计入伤害与分数率，护盾不改变 BossHealth 的任何数值。
library;

import 'boss_health.dart';

/// 学段对应的攻击间隔（每答 N 题攻击一次）。
int bossAttackInterval(String level) => level == 'primary' ? 5 : 4;

class BossBattle {
  const BossBattle({
    required this.health,
    required this.attackInterval,
    this.answered = 0,
    this.shielded = false,
    this.shieldsBroken = 0,
    this.attacks = 0,
    this.lastPhase = 1,
  }) : assert(attackInterval > 0);

  factory BossBattle.start({required int total, required String level}) =>
      BossBattle(
        health: BossHealth(total: total),
        attackInterval: bossAttackInterval(level),
      );

  final BossHealth health;
  final int attackInterval;
  final int answered;
  final bool shielded;
  final int shieldsBroken;
  final int attacks;
  final int lastPhase;

  /// 当前题是否为关键题（护盾存在时）。
  bool get isKeyQuestion => shielded && !health.defeated;

  /// 蓄力中：再答一题就会发动攻击。
  bool get charging => !health.defeated && (answered + 1) % attackInterval == 0;

  bool get defeated => health.defeated;

  /// 提交一题结果，返回新状态与动画事件。
  BossStep answer({required bool correct}) {
    if (health.defeated) return BossStep(this);
    final wasKey = isKeyQuestion;
    final next = correct ? health.hit() : health.miss();
    final n = answered + 1;
    final attacked = n % attackInterval == 0 && !next.defeated;
    var shield = shielded;
    var broken = false;
    var raised = false;
    if (wasKey && correct) {
      shield = false;
      broken = true;
    }
    if (next.phase > lastPhase && !next.defeated) {
      shield = true;
      raised = true;
    }
    if (next.defeated) shield = false;
    return BossStep(
      BossBattle(
        health: next,
        attackInterval: attackInterval,
        answered: n,
        shielded: shield,
        shieldsBroken: shieldsBroken + (broken ? 1 : 0),
        attacks: attacks + (attacked ? 1 : 0),
        lastPhase: next.phase > lastPhase ? next.phase : lastPhase,
      ),
      attacked: attacked,
      shieldBroken: broken,
      shieldRaised: raised,
    );
  }
}

class BossStep {
  const BossStep(
    this.state, {
    this.attacked = false,
    this.shieldBroken = false,
    this.shieldRaised = false,
  });
  final BossBattle state;
  final bool attacked;
  final bool shieldBroken;
  final bool shieldRaised;
}
