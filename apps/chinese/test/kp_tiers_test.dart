import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// 语文 kp-tiers：编码都在 kp-idmap 里；组同课、≤3 点；不考有原因；运行时副本与 docs 一致。
void main() {
  final tiers = jsonDecode(
    File('../../docs/data/chinese-g3a-kp-tiers.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final idmap = jsonDecode(
    File('../../docs/data/chinese-g3a-kp-idmap.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final byService = {
    for (final e in idmap['map'] as List)
      (e as Map)['serviceId'] as String: e['mapId'] as String,
  };

  test('运行时副本与 docs/data 逐字节一致', () {
    expect(
      File('assets/tongbian/g3a/kp-tiers.json').readAsStringSync(),
      File('../../docs/data/chinese-g3a-kp-tiers.json').readAsStringSync(),
    );
  });

  test('所有编码都在 kp-idmap 里；不考都有原因', () {
    final aware = (tiers['aware'] as List).cast<String>();
    final untested = (tiers['untested'] as List).cast<String>();
    final reason = tiers['untestedReason'] as Map<String, dynamic>;
    for (final s in [...aware, ...untested]) {
      expect(byService.containsKey(s), isTrue, reason: s);
    }
    for (final s in untested) {
      expect((reason[s] as String?)?.isNotEmpty, isTrue, reason: s);
    }
    expect(untested.length, reason.length);
  });

  test('每组 2–3 点、同一课、不含不考点', () {
    final untested = (tiers['untested'] as List).toSet();
    final groups = tiers['groups'] as Map<String, dynamic>;
    expect(groups, isNotEmpty);
    groups.forEach((name, v) {
      final mem = ((v as Map)['members'] as List).cast<String>();
      expect(mem.length, inInclusiveRange(2, 3), reason: name);
      final lessons = {
        for (final m in mem) byService[m]!.split('.').sublist(2, 4).join('.'),
      };
      expect(lessons.length, 1, reason: '$name 跨课');
      for (final m in mem) {
        expect(untested.contains(m), isFalse, reason: '$name 含不考点');
      }
    });
  });

  test('82 个课后点都有判定：考或不考', () {
    final acs = byService.entries.where(
      (e) => RegExp(r'\.ac\d+$').hasMatch(e.value),
    );
    expect(acs.length, 82);
    final untested = (tiers['untested'] as List).toSet();
    final inGroup = {
      for (final v in (tiers['groups'] as Map).values)
        ...((v as Map)['members'] as List),
    };
    for (final e in acs) {
      if (!untested.contains(e.key)) {
        // 考的点：单独考或在某组里，不会同时又是不考
        expect(untested.contains(e.key) && inGroup.contains(e.key), isFalse);
      }
    }
    // 朗读、背诵、习作、口语交际类不考
    for (final m in byService.entries.where(
      (e) =>
          e.value.endsWith('.unit.composition') ||
          e.value.endsWith('.unit.speak'),
    )) {
      expect(untested.contains(m.key), isTrue, reason: m.value);
    }
  });
}
