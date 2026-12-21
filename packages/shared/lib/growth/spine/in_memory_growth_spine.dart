/// 成长主线引擎（S-63-a，growth-spine.md §4–§8、§11）。
///
/// 账本走 [ProgressStorage]，键 `<subject>.<userId>.growth`；只增不扣，段位读自账本，
/// 追加数据不会改变已发的段。不含界面。
library in_memory_growth_spine;

import 'dart:convert';

import '../../core/core.dart';
import '../../progress/progress_store.dart';
import 'spine_data.dart';
import 'spine_models.dart';

/// 一个用户在一科下的账本（三条账 + 功力 + 材料）。
class _Ledger {
  final Set<String> achievements = {};
  final Map<String, Grant> grants = {};
  final List<SegmentGrant> segments = [];
  final Map<String, int> power = {};
  final Set<String> unitsPassed = {}; // `<volumeId>:<unitId>`
  final Set<String> firstTry = {}; // 同上，仅首次即通过
  final Map<String, int> materials = {};

  factory _Ledger.fromJson(Map<String, Object?> j) {
    final l = _Ledger();
    l.achievements.addAll(((j['achievements'] as List?) ?? const []).cast<String>());
    for (final g in (j['grants'] as List? ?? const [])) {
      final grant = Grant.fromJson((g as Map).cast<String, Object?>());
      l.grants[grant.grantId] = grant;
    }
    for (final s in (j['segments'] as List? ?? const [])) {
      l.segments.add(SegmentGrant.fromJson((s as Map).cast<String, Object?>()));
    }
    (j['power'] as Map? ?? const {}).forEach((k, v) => l.power[k as String] = v as int);
    l.unitsPassed.addAll(((j['unitsPassed'] as List?) ?? const []).cast<String>());
    l.firstTry.addAll(((j['firstTry'] as List?) ?? const []).cast<String>());
    (j['materials'] as Map? ?? const {}).forEach((k, v) => l.materials[k as String] = v as int);
    return l;
  }

  _Ledger();

  Map<String, Object?> toJson() => {
        'schema': 1,
        'achievements': achievements.toList()..sort(),
        'grants': grants.values.map((g) => g.toJson()).toList(),
        'segments': segments.map((s) => s.toJson()).toList(),
        'power': power,
        'unitsPassed': unitsPassed.toList()..sort(),
        'firstTry': firstTry.toList()..sort(),
        'materials': materials,
      };
}

class InMemoryGrowthSpine implements GrowthSpine {
  InMemoryGrowthSpine({
    required this.ladder,
    required this.belts,
    required List<VolumeData> volumes,
    ProgressStorage? storage,
  })  : storage = storage ?? InMemoryProgressStorage(),
        _volumes = {for (final v in volumes) v.volumeId: v};

  final RankLadder ladder;
  final BeltTable belts;
  final ProgressStorage storage;
  final Map<String, VolumeData> _volumes;

  Future<void> _tail = Future.value();

  /// 串行化：同一进程内的 report 按调用顺序依次读写账本，避免并发覆盖。
  Future<T> _serial<T>(Future<T> Function() job) {
    final done = _tail.then((_) => job());
    _tail = done.then((_) {}, onError: (_) {});
    return done;
  }

  ProgressKey _key(UserId u, SubjectCode s) => ProgressKey(subject: s, userId: u, scope: 'growth');

  Future<_Ledger> _load(UserId u, SubjectCode s) async {
    final raw = await storage.read(_key(u, s));
    if (raw == null) return _Ledger();
    return _Ledger.fromJson((jsonDecode(raw) as Map).cast<String, Object?>());
  }

  Future<void> _save(UserId u, SubjectCode s, _Ledger l) => storage.write(_key(u, s), jsonEncode(l.toJson()));

  // ───────────────────────── 写：report ─────────────────────────

  @override
  Future<GrowthOutcome> report(Achievement a) => _serial(() async {
        final ledger = await _load(a.userId, a.subject);
        if (ledger.achievements.contains(a.achievementId)) {
          return GrowthOutcome.duplicate(a.achievementId);
        }
        final subject = a.subject.wireName;
        final grants = <Grant>[];
        final segments = <SegmentGrant>[];
        RankChange? change;
        var powerAdded = 0;

        switch (a.kind) {
          case AchievementKind.mastery:
            _applyMastery(ledger, a, subject, grants);
          case AchievementKind.unitExam:
            powerAdded = _applyUnitExam(ledger, a, subject, grants);
          case AchievementKind.volumeFinal:
            final r = _applyVolumeFinal(ledger, a, subject, grants, segments);
            powerAdded = r.$1;
            change = r.$2;
          case AchievementKind.material:
            ledger.materials[a.refId] = (ledger.materials[a.refId] ?? 0) + 1;
        }
        _applyUnlocks(ledger, a, subject, grants);

        ledger.achievements.add(a.achievementId);
        await _save(a.userId, a.subject, ledger);
        return GrowthOutcome(
          achievementId: a.achievementId,
          duplicate: false,
          newGrants: grants,
          newSegments: segments,
          rankChange: change,
          powerAdded: powerAdded,
        );
      });

  void _applyMastery(_Ledger l, Achievement a, String subject, List<Grant> out) {
    final level = (a.detail['level'] as int?) ?? 1;
    for (final v in _volumes.values.where((v) => v.subject == subject)) {
      for (final g in v.gear.gear.where((g) => g.knowledgePointId == a.refId)) {
        final tier = g.tierFor(level);
        if (tier == null) continue;
        final old = l.grants[g.gearId];
        if (old != null && (old.level ?? 0) >= tier.level) continue; // 只升不降
        final grant = old == null
            ? Grant(grantId: g.gearId, type: 'gear', refId: g.knowledgePointId, at: a.achievedAt, level: tier.level)
            : old.withLevel(tier.level, a.achievedAt);
        l.grants[g.gearId] = grant;
        out.add(grant);
      }
    }
  }

  int _applyUnitExam(_Ledger l, Achievement a, String subject, List<Grant> out) {
    final vol = ladder.volumeOfUnit(subject, a.refId);
    if (vol == null) return 0; // 册表里没有该单元：不发放
    final unitKey = '${vol.volumeId}:${a.refId}';
    if (!l.unitsPassed.add(unitKey)) return 0; // 重考通过同一单元不重复发
    if (a.detail['attempt'] == 1) l.firstTry.add(unitKey);
    final gain = vol.unitGains[a.refId]!;
    l.power[vol.volumeId] = (l.power[vol.volumeId] ?? 0) + gain;
    final page = _volumes[vol.volumeId]?.codex.pageOfUnit(a.refId);
    if (page != null) _grant(l, out, Grant(grantId: page.pageId, type: 'codexPage', refId: a.refId, at: a.achievedAt));
    return gain;
  }

  (int, RankChange?) _applyVolumeFinal(
    _Ledger l,
    Achievement a,
    String subject,
    List<Grant> out,
    List<SegmentGrant> segOut,
  ) {
    final vol = ladder.volume(a.refId);
    if (vol == null || vol.subject != subject) return (0, null);
    if (l.segments.any((s) => s.volumeId == vol.volumeId)) return (0, null); // 重考通过不重复发
    final before = _rankOfSegments(subject, l.segments);
    final titleBefore = l.segments.where((s) => s.titleId == vol.titleId).length;

    for (var no = 1; no <= vol.finishSegments; no++) {
      final n = titleBefore + no;
      final beltId = 'belt.$subject.${vol.titleId}.$n';
      final seg = SegmentGrant(
        subject: SubjectCode.fromWire(subject),
        volumeId: vol.volumeId,
        titleId: vol.titleId,
        segmentNo: no,
        beltGrantId: beltId,
      );
      l.segments.add(seg);
      segOut.add(seg);
      _grant(l, out, Grant(grantId: beltId, type: 'belt', refId: vol.titleId, at: a.achievedAt));
    }
    l.power[vol.volumeId] = (l.power[vol.volumeId] ?? 0) + vol.finishBonus;

    _grant(l, out, Grant(grantId: 'certificate.${vol.volumeId}', type: 'certificate', refId: vol.volumeId, at: a.achievedAt));
    _grant(l, out, Grant(grantId: 'avatar.volumeFinal.${vol.volumeId}', type: 'avatarUnlock', refId: vol.volumeId, at: a.achievedAt));
    final data = _volumes[vol.volumeId];
    if (data != null) {
      // 缺页仍装订，不因缺页拒发（只加不扣）。
      _grant(l, out, Grant(grantId: data.codex.bookId, type: 'codexBook', refId: vol.volumeId, at: a.achievedAt));
    }
    if (vol.unitGains.keys.every((u) => l.firstTry.contains('${vol.volumeId}:$u'))) {
      _grant(l, out, Grant(grantId: 'honor.zhuangyuan.${vol.volumeId}', type: 'honor', refId: vol.volumeId, at: a.achievedAt));
    }

    final change = RankChange(
      subject: SubjectCode.fromWire(subject),
      fromTitleId: before.titleId,
      toTitleId: _rankOfSegments(subject, l.segments).titleId!,
      segmentsAdded: vol.finishSegments,
      firstTimeInTitle: titleBefore == 0,
    );
    return (vol.finishBonus, change);
  }

  void _applyUnlocks(_Ledger l, Achievement a, String subject, List<Grant> out) {
    final abilities = _abilitiesOf(l, subject);
    final rank = _rankOfSegments(subject, l.segments);
    for (final v in _volumes.values.where((v) => v.subject == subject)) {
      for (final u in v.unlocks.unlocks) {
        if (l.grants.containsKey(u.unlockId)) continue;
        if (!u.requiresAbilities.every(abilities.contains)) continue;
        if (u.requiresTitleId != null && !_rankMeets(rank, l.segments, u)) continue;
        _grant(l, out, Grant(grantId: u.unlockId, type: 'unlock', refId: u.target, at: a.achievedAt));
      }
    }
  }

  bool _rankMeets(RankState rank, List<SegmentGrant> segs, UnlockEntry u) {
    final want = ladder.title(u.requiresTitleId!);
    final have = rank.titleId == null ? null : ladder.title(rank.titleId!);
    if (want == null || have == null) return false;
    if (have.order > want.order) return true;
    return segs.where((s) => s.titleId == want.titleId).length >= u.requiresMinSegments;
  }

  /// 仅当账本里没有这个物件时才发（只加不扣、不重复）。
  void _grant(_Ledger l, List<Grant> out, Grant g) {
    if (l.grants.containsKey(g.grantId)) return;
    l.grants[g.grantId] = g;
    out.add(g);
  }

  // ───────────────────────── 读 ─────────────────────────

  Set<String> _abilitiesOf(_Ledger l, String subject) {
    final levels = {
      for (final g in l.grants.values.where((g) => g.type == 'gear')) g.grantId: g.level ?? 1,
    };
    return {
      for (final v in _volumes.values.where((v) => v.subject == subject))
        for (final ab in v.abilities.abilities)
          if (ab.satisfiedBy(levels)) ab.abilityId,
    };
  }

  RankState _rankOfSegments(String subject, List<SegmentGrant> segs) {
    final sc = SubjectCode.fromWire(subject);
    if (segs.isEmpty) return RankState(subject: sc, totalSegments: 0, titleId: null, segmentsInTitle: 0);
    RankTitle? top;
    for (final s in segs) {
      final t = ladder.title(s.titleId);
      if (t != null && (top == null || t.order > top.order)) top = t;
    }
    return RankState(
      subject: sc,
      totalSegments: segs.length,
      titleId: top?.titleId,
      segmentsInTitle: top == null ? 0 : segs.where((s) => s.titleId == top!.titleId).length,
    );
  }

  @override
  Future<Set<String>> abilities(UserId userId, SubjectCode subject) async =>
      _abilitiesOf(await _load(userId, subject), subject.wireName);

  @override
  Future<Set<String>> unlocked(UserId userId, SubjectCode subject) async {
    final l = await _load(userId, subject);
    return {for (final g in l.grants.values.where((g) => g.type == 'unlock')) g.grantId};
  }

  @override
  Future<RankState> rank(UserId userId, {SubjectCode? subject}) async {
    if (subject != null) {
      return _rankOfSegments(subject.wireName, (await _load(userId, subject)).segments);
    }
    var total = 0;
    for (final s in SubjectCode.values) {
      total += (await _load(userId, s)).segments.length;
    }
    String? titleId;
    for (final o in ladder.overall) {
      if (total >= o.minTotalSegments) titleId = o.titleId;
    }
    return RankState(subject: null, totalSegments: total, titleId: titleId, segmentsInTitle: total);
  }

  @override
  Future<Backpack> backpack(UserId userId, {SubjectCode? subject}) async {
    final gear = <Grant>[], pages = <Grant>[], books = <Grant>[], beltList = <Grant>[], honors = <Grant>[];
    final materials = <String, int>{};
    for (final s in subject == null ? SubjectCode.values : [subject]) {
      final l = await _load(userId, s);
      for (final g in l.grants.values) {
        switch (g.type) {
          case 'gear':
            gear.add(g);
          case 'codexPage':
            pages.add(g);
          case 'codexBook':
            books.add(g);
          case 'belt':
            beltList.add(g);
          case 'honor':
            honors.add(g);
        }
      }
      l.materials.forEach((k, v) => materials[k] = (materials[k] ?? 0) + v);
    }
    return Backpack(
      gear: gear,
      materials: materials,
      codexPages: pages,
      codexBooks: books,
      belts: beltList,
      honors: honors,
    );
  }

  /// 册内修为（只增）。
  Future<VolumeProgress> volumeProgress(UserId userId, String volumeId) async {
    final vol = ladder.volume(volumeId);
    if (vol == null) throw ArgumentError.value(volumeId, 'volumeId', 'unknown volume');
    final l = await _load(userId, SubjectCode.fromWire(vol.subject));
    return VolumeProgress(l.power[volumeId] ?? 0, vol.totalPower);
  }

  /// 能否报名结业大考（`requiresUnitExams: all` 时须本册全部论学台已通过）。
  Future<bool> canEnrollFinal(UserId userId, String volumeId) async {
    final vol = ladder.volume(volumeId);
    if (vol == null) return false;
    final data = _volumes[volumeId];
    final needAll = data?.exam.volumeFinal.requiresAllUnitExams ?? true;
    if (!needAll) return true;
    final l = await _load(userId, SubjectCode.fromWire(vol.subject));
    return vol.unitGains.keys.every((u) => l.unitsPassed.contains('$volumeId:$u'));
  }
}
