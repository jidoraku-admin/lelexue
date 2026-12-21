/// 成长主线数据校验器（S-63-a，growth-spine.md §11）。纯函数，返回错误列表，空表示通过。
library spine_validator;

import 'spine_data.dart';

final RegExp _idPattern = RegExp(r'^[a-z0-9._]+$');

/// 表里不得出现的个人信息键。
const Set<String> personalInfoKeys = {
  'realname', 'photo', 'avatarurl', 'phone', 'birthday', 'school', 'idcard', 'email', 'address', 'classname',
};

/// 考场表里不得出现的催促/扣减/比较字段。
const Set<String> forbiddenExamKeys = {'timelimit', 'penalty', 'ranking', 'rank_compare', 'deduct'};

/// 解锁条件里不得出现的类型（付费、邀请、连续天数）。
const Set<String> forbiddenUnlockWords = {'pay', 'paid', 'purchase', 'invite', 'streak', 'consecutive'};

/// 递归检查原始 JSON 中的黑名单键；[keys] 为小写键集合。
List<String> scanForbiddenKeys(Object? node, Set<String> keys, {String path = r'$'}) {
  final errors = <String>[];
  if (node is Map) {
    node.forEach((k, v) {
      if (keys.contains(k.toString().toLowerCase())) errors.add('$path.$k 为禁用字段');
      errors.addAll(scanForbiddenKeys(v, keys, path: '$path.$k'));
    });
  } else if (node is List) {
    for (var i = 0; i < node.length; i++) {
      errors.addAll(scanForbiddenKeys(node[i], keys, path: '$path[$i]'));
    }
  }
  return errors;
}

void _checkIds(String what, Iterable<String> ids, List<String> errors) {
  final seen = <String>{};
  for (final id in ids) {
    if (!_idPattern.hasMatch(id)) errors.add('$what id 须为小写字母、数字、点、下划线：$id');
    if (!seen.add(id)) errors.add('$what id 重复：$id');
  }
}

/// 称号表 + 册表 + 综合表。
List<String> validateLadder(RankLadder ladder) {
  final errors = <String>[];
  final titles = [...ladder.titles]..sort((a, b) => a.order.compareTo(b.order));
  for (var i = 0; i < titles.length; i++) {
    if (titles[i].order != i + 1) errors.add('称号 order 须从 1 连续：${titles[i].titleId}');
  }
  _checkIds('称号', ladder.titles.map((t) => t.titleId), errors);
  _checkIds('册', ladder.volumes.map((v) => v.volumeId), errors);
  for (final v in ladder.volumes) {
    final t = ladder.title(v.titleId);
    if (t == null) {
      errors.add('册 ${v.volumeId} 引用了不存在的称号 ${v.titleId}');
      continue;
    }
    if (v.finishSegments < 1) errors.add('册 ${v.volumeId} finishSegments 须 ≥1');
    if (v.finishBonus < 0 || v.unitGains.values.any((g) => g < 0)) errors.add('册 ${v.volumeId} 功力不得为负');
    final budget = v.finishSegments * t.powerPerSegment;
    if (v.totalPower != budget) {
      errors.add('册 ${v.volumeId} 功力预算不等：${v.totalPower} ≠ $budget');
    }
  }
  var last = 0;
  for (final o in ladder.overall) {
    if (ladder.title(o.titleId) == null) errors.add('综合表引用了不存在的称号 ${o.titleId}');
    if (o.minTotalSegments <= last) errors.add('综合表 minTotalSegments 须严格递增');
    last = o.minTotalSegments;
  }
  return errors;
}

/// 发布快照只追加：[previous] 里的称号、册不得删除或改值。
List<String> validateAppendOnly(RankLadder previous, RankLadder current) {
  final errors = <String>[];
  for (final t in previous.titles) {
    final c = current.title(t.titleId);
    if (c == null) {
      errors.add('称号 ${t.titleId} 被删除');
    } else if (c.order != t.order || c.powerPerSegment != t.powerPerSegment) {
      errors.add('称号 ${t.titleId} 的 order 或 powerPerSegment 被改');
    }
  }
  for (final v in previous.volumes) {
    final c = current.volume(v.volumeId);
    if (c == null) {
      errors.add('册 ${v.volumeId} 被删除');
      continue;
    }
    final same = c.titleId == v.titleId &&
        c.finishSegments == v.finishSegments &&
        c.finishBonus == v.finishBonus &&
        c.unitGains.length == v.unitGains.length &&
        v.unitGains.entries.every((e) => c.unitGains[e.key] == e.value);
    if (!same) errors.add('册 ${v.volumeId} 已发布数值被改');
  }
  return errors;
}

/// 一册的各科表。[knownKnowledgePoints] 非空时检查装备引用的知识点存在。
List<String> validateVolumeData(
  VolumeData data,
  RankLadder ladder, {
  Set<String>? knownKnowledgePoints,
}) {
  final errors = <String>[];
  final volume = ladder.volume(data.volumeId);
  if (volume == null) errors.add('册表里没有 ${data.volumeId}');

  _checkIds('装备', data.gear.gear.map((g) => g.gearId), errors);
  _checkIds('能力', data.abilities.abilities.map((a) => a.abilityId), errors);
  _checkIds('解锁', data.unlocks.unlocks.map((u) => u.unlockId), errors);
  _checkIds('古籍页', data.codex.pages.map((p) => p.pageId), errors);

  final gearIds = data.gear.gear.map((g) => g.gearId).toSet();
  for (final g in data.gear.gear) {
    if (g.tiers.isEmpty) errors.add('装备 ${g.gearId} 没有档位');
    for (final t in g.tiers) {
      if (t.name.trim().isEmpty) errors.add('装备 ${g.gearId} 档位 ${t.level} 名称为空');
    }
    if (g.kind != 'gear' && g.kind != 'move') errors.add('装备 ${g.gearId} kind 只能是 gear 或 move');
    if (knownKnowledgePoints != null && !knownKnowledgePoints.contains(g.knowledgePointId)) {
      errors.add('装备 ${g.gearId} 的知识点 ${g.knowledgePointId} 不在内容包');
    }
  }
  final abilityIds = data.abilities.abilities.map((a) => a.abilityId).toSet();
  for (final a in data.abilities.abilities) {
    for (final r in a.requires) {
      if (!gearIds.contains(r.gearId)) errors.add('能力 ${a.abilityId} 引用了不存在的装备 ${r.gearId}');
    }
  }
  for (final u in data.unlocks.unlocks) {
    if (!const {'game', 'stage', 'mode'}.contains(u.kind)) {
      errors.add('解锁 ${u.unlockId} kind 不合法：${u.kind}');
    }
    for (final a in u.requiresAbilities) {
      if (!abilityIds.contains(a)) errors.add('解锁 ${u.unlockId} 引用了不存在的能力 $a');
    }
    if (u.requiresTitleId != null && ladder.title(u.requiresTitleId!) == null) {
      errors.add('解锁 ${u.unlockId} 引用了不存在的称号 ${u.requiresTitleId}');
    }
  }
  if (volume != null) {
    for (final unit in volume.unitGains.keys) {
      if (data.codex.pageOfUnit(unit) == null) errors.add('单元 $unit 没有古籍页');
    }
    for (final p in data.codex.pages) {
      if (!volume.unitGains.containsKey(p.unitId)) errors.add('古籍页 ${p.pageId} 的单元 ${p.unitId} 不在册表');
    }
  }
  return errors;
}

/// 原始 JSON 的红线检查：个人信息键、考场的催促/扣减字段、解锁的付费/邀请/连签。
List<String> validateRawTables({
  Map<String, Object?>? exam,
  Map<String, Object?>? unlocks,
  required List<Map<String, Object?>> all,
}) {
  final errors = <String>[];
  for (final t in all) {
    errors.addAll(scanForbiddenKeys(t, personalInfoKeys));
  }
  if (exam != null) {
    errors.addAll(scanForbiddenKeys(exam, forbiddenExamKeys));
    final retakes = <Object?>[];
    void walk(Object? n) {
      if (n is Map) {
        if (n.containsKey('retake')) retakes.add(n['retake']);
        n.values.forEach(walk);
      } else if (n is List) {
        n.forEach(walk);
      }
    }

    walk(exam);
    for (final r in retakes) {
      if (r != 'unlimited') errors.add('retake 只接受 unlimited：$r');
    }
  }
  if (unlocks != null) {
    final text = unlocks.toString().toLowerCase();
    for (final w in forbiddenUnlockWords) {
      if (RegExp('[^a-z]$w').hasMatch(text)) errors.add('解锁条件出现禁用类型：$w');
    }
  }
  return errors;
}
