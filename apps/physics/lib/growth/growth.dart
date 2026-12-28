// 物理跨关卡经验与等级（PH-IN-4，physics.md 第 2.4 节）。
//
// 经验只来自掌握：同一知识点的 2★ 经验只给一次（与共享游戏化规则一致）；
// 1★ 不发经验（mastery_rules.dart）。等级由累计经验决定，只决定装备与观测区域，
// 不决定能否进入下一章。掌握事件以业务字段入队，由数据平台生成 eventId 并去重。
import 'dart:convert';

import 'package:shared/core/core.dart';
import 'package:shared/progress/lesson_lamps.dart';
import 'package:shared/progress/progress_store.dart';

import '../core/catalog.dart';
import '../data/knowledge_points.dart';
import '../mastery/mastery_settlement.dart';

/// 一次掌握：知识点与星级。
class MasteryGrant {
  const MasteryGrant(this.knowledgePointId, this.level);
  final String knowledgePointId;
  final int level;
  String get key => '$knowledgePointId#$level';
}

/// 第 [level] 级升到下一级所需经验：20、30、40……
int xpToNextLevel(int level) => 20 + 10 * (level - 1);

class PhysicsGrowth {
  const PhysicsGrowth({this.xp = 0, this.granted = const {}});

  final int xp;

  /// 已记录的「知识点#星级」。
  final Set<String> granted;

  /// 当前等级（从 1 起）。
  int get level => _split().$1;

  /// 本级已获得经验。
  int get xpInLevel => _split().$2;

  int get xpForThisLevel => xpToNextLevel(level);

  (int, int) _split() {
    var lv = 1;
    var left = xp;
    while (left >= xpToNextLevel(lv)) {
      left -= xpToNextLevel(lv);
      lv++;
    }
    return (lv, left);
  }

  /// 记录一次掌握。返回新状态；同一知识点同一星级重复记录不再加经验。
  /// 只有 2★ 发经验（[physicsLevel2Experience]）。
  (PhysicsGrowth, bool) record(MasteryGrant g) {
    if (granted.contains(g.key)) return (this, false);
    final gain = g.level == 2 ? physicsLevel2Experience : 0;
    return (PhysicsGrowth(xp: xp + gain, granted: {...granted, g.key}), true);
  }

  String toJson() =>
      jsonEncode({'version': 1, 'xp': xp, 'granted': granted.toList()..sort()});

  static PhysicsGrowth? tryParse(String raw) {
    try {
      final m = jsonDecode(raw) as Map<String, dynamic>;
      if (m['version'] != 1) return null;
      final xp = m['xp'] as int;
      if (xp < 0) return null;
      return PhysicsGrowth(
        xp: xp,
        granted: (m['granted'] as List).cast<String>().toSet(),
      );
    } catch (_) {
      return null;
    }
  }
}

class PhysicsGrowthRepository {
  PhysicsGrowthRepository(
    this._storage, {
    required this.userId,
    this.scopeSuffix,
    this.legacy = true,
  });

  final ProgressStorage _storage;
  final UserId userId;

  /// 版本册后缀（如 `pep.g8a`）；空表示沿用旧键 `growth`（PH-IN-25，规则同章节进度）。
  final String? scopeSuffix;
  final bool legacy;

  ProgressKey _keyOf(String scope) =>
      ProgressKey(subject: SubjectCode.physics, userId: userId, scope: scope);

  ProgressKey get _key =>
      _keyOf(scopeSuffix == null ? 'growth' : 'growth.$scopeSuffix');

  Future<PhysicsGrowth> load() async {
    try {
      var raw = await _storage.read(_key);
      var migrated = false;
      if (raw == null && scopeSuffix != null && legacy) {
        raw = await _storage.read(_keyOf('growth'));
        migrated = raw != null;
      }
      final g = raw == null ? null : PhysicsGrowth.tryParse(raw);
      if (g != null && migrated) await _storage.write(_key, g.toJson());
      return g ?? const PhysicsGrowth();
    } catch (_) {
      return const PhysicsGrowth();
    }
  }

  Future<void> save(PhysicsGrowth g) async {
    try {
      await _storage.write(_key, g.toJson());
    } catch (_) {}
  }
}

/// 发布函数：成功正常返回，失败抛错。
typedef MasterySender = Future<void> Function(Map<String, Object?> payload);

/// MasteryChanged 业务字段（不含 eventId，由数据平台生成）。
Map<String, Object?> physicsMasteryPayload(
  MasteryGrant g, {
  required UserId userId,
  required DateTime achievedAt,
}) => <String, Object?>{
  'userId': userId.value,
  'subject': SubjectCode.physics.wireName,
  'knowledgePointId': g.knowledgePointId,
  'level': g.level,
  'achievedAt': achievedAt.toUtc().toIso8601String(),
};

/// 掌握事件发布队列：先进先出，失败即停并保留重试；同一知识点同一星级只入队一次。
class PhysicsMasteryPublisher {
  PhysicsMasteryPublisher({
    required this.userId,
    required this.sender,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final UserId userId;
  final MasterySender sender;
  final DateTime Function() _now;
  final List<(MasteryGrant, DateTime)> _queue = [];
  final Set<String> _seen = {};
  bool _running = false;

  int get pendingCount => _queue.length;

  void enqueue(MasteryGrant g) {
    // 服务端必回 400 的 id 不入队，也不重试。
    if (!isServerAcceptableKnowledgePointId(g.knowledgePointId)) return;
    if (_seen.add(g.key)) _queue.add((g, _now().toUtc()));
  }

  Future<int> flush() async {
    if (_running) return 0;
    _running = true;
    var sent = 0;
    try {
      while (_queue.isNotEmpty) {
        final (g, at) = _queue.first;
        try {
          await sender(
            physicsMasteryPayload(g, userId: userId, achievedAt: at),
          );
        } catch (_) {
          break;
        }
        _queue.removeAt(0);
        sent++;
      }
    } finally {
      _running = false;
    }
    return sent;
  }
}

/// 把「单元码 + 来源键」映射成服务端接受的知识点 id（PH-IN-155）：
/// `physics.g8.v1.uNN.kNNN`。单元码如 ch03 → u03；来源键 p1～p9 → k001～k009（与知识点表的
/// Boss 考点序号一致），boss → k900，其余（玩法页、关卡 id）按键稳定散列到 k100～k899。
/// 同一来源键永远得到同一 id；结果必过 [isServerAcceptableKnowledgePointId]。
String physicsKnowledgePointId(String unitCode, String key) {
  final n = int.tryParse(unitCode.replaceAll(RegExp(r'\D'), '')) ?? 0;
  final unit = (n < 1 ? 1 : (n > 99 ? 99 : n)).toString().padLeft(2, '0');
  final slice = RegExp(r'^p([1-9])$').firstMatch(key);
  final int k;
  if (slice != null) {
    k = int.parse(slice.group(1)!);
  } else if (key == 'boss') {
    k = 900;
  } else {
    var h = 0x811c9dc5;
    for (final c in key.codeUnits) {
      h = ((h ^ c) * 0x01000193) & 0xffffffff;
    }
    k = 100 + h % 800;
  }
  return 'physics.g8.v1.u$unit.k${k.toString().padLeft(3, '0')}';
}

/// 闯关对应的掌握：P2 为应用（2★），其余为识别（1★）；单元码来自目录中该闯关所在单元。
List<MasteryGrant> grantsForSlice(String sliceName) {
  final unit = PhysicsCatalog.current.units.firstWhere(
    (u) => u.steps.any((s) => s.type == 'slice' && s.level == sliceName),
  );
  return [
    MasteryGrant(
      physicsKnowledgePointId(unit.code, sliceName),
      sliceName == 'p2' ? 2 : 1,
    ),
  ];
}

/// 章 Boss 通过记应用级（2★）。
List<MasteryGrant> grantsForBoss(int chapter) => [
  MasteryGrant(
    physicsKnowledgePointId(PhysicsCatalog.current.unitKey(chapter), 'boss'),
    2,
  ),
];

/// 把本地授予（`physics.<单元码>.<关卡/页面/boss>`）换成服务端接受的知识点 id（PH-IN-155）。
///
/// 服务端要求 `physics.g8.v1.uNN.kNNN`。取单元内 bossPoint 与关卡名相同的知识点；
/// 没有对应时取该单元第一个知识点。表里查不到或格式不合格返回 null，调用方丢弃（重试无意义）。
String? serverKnowledgePointId(KnowledgePointTable? table, String localId) {
  if (isServerAcceptableKnowledgePointId(localId)) {
    if (table == null) return localId;
    // 格式合格但不在知识点名称表里的（Boss 的 k900、页面键散列出的 k100～k899）：
    // hub 按名称表过滤已学，查不到名称就不计入，所以要归到所属单元表内的知识点（PH-IN-172）。
    if (table.points.any((p) => p.id == localId)) return localId;
    final m = RegExp(r'\.u(\d{2})\.k\d{3}$').firstMatch(localId);
    if (m == null) return null;
    final inUnit = table.points.where((p) => p.unit == 'ch${m.group(1)}').toList();
    if (inUnit.isEmpty) return null;
    final boss = inUnit.where((p) => p.bossPoint == 'boss').firstOrNull;
    return (boss ?? inUnit.first).id;
  }
  if (table == null) return null;
  final parts = localId.split('.');
  if (parts.length < 3 || parts.first != 'physics') return null;
  final unit = parts[1];
  final key = parts.sublist(2).join('.');
  final inUnit = table.points.where((p) => p.unit == unit).toList();
  if (inUnit.isEmpty) return null;
  final hit = inUnit.where((p) => p.bossPoint == key).firstOrNull ?? inUnit.first;
  return isServerAcceptableKnowledgePointId(hit.id) ? hit.id : null;
}

/// 发送前自检：不合格的 id 服务端必回 400，重试无意义，丢弃不入队。
bool physicsGrantSendable(MasteryGrant g) =>
    isServerAcceptableKnowledgePointId(g.knowledgePointId);
