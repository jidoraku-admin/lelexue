import 'toc_fixture.dart';
import 'volume_paths.dart';

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/domain/chinese_growth.dart';
import 'package:lelexue_chinese/domain/knowledge_map.dart';
import 'package:lelexue_chinese/domain/mastery.dart';
import 'package:lelexue_chinese/domain/mastery_publisher.dart';
import 'package:shared/core/user_id.dart';

Map<String, dynamic> _json(String p) =>
    jsonDecode(File(p).readAsStringSync()) as Map<String, dynamic>;

ChineseMastery _mastery() => ChineseMastery.fromJson(
  _json('mastery-rules/chinese.json'),
  _json('mastery-rules/chinese-xp.json'),
);

void main() {
  final map = ChineseKnowledgeMap.fromJson(
    _json('$testVolumeDir/chinese-knowledge-points.json'),
  );

  test('每个单元的字词题都映射到合法知识点编号', () {
    for (final u in testToc().unitNumbers) {
      final d = _json('$testVolumeDir/chinese-unit$u.json');
      final ids = <String, List<String>>{
        'match': [for (final p in d['stepA_match']['pairs']) p['id'] as String],
        'radical': [
          d['stepB_cardplay']['start']['id'] as String,
          for (final c in d['stepB_cardplay']['hand']) c['id'] as String,
        ],
        'falling': [
          for (final c in [
            ...d['stepC_falling']['targets'],
            ...d['stepC_falling']['distractors'],
          ])
            c['id'] as String,
        ],
        'sentence': ['x'],
        'transfer': ['x'],
        'reading': ['x'],
        'wordchain': ['x'],
      };
      for (final e in ids.entries) {
        for (final id in e.value) {
          final kp = map.kpFor(u, e.key, id);
          expect(isValidChineseKnowledgePointId(kp), isTrue, reason: kp);
          expect(kp.contains('.u${u.toString().padLeft(2, '0')}.'), isTrue);
          expect(kp.contains('.k9'), isFalse, reason: '$u ${e.key} $id 走了兜底');
        }
      }
    }
  });

  test('知识点前缀、单元与册目录元数据一致（CH-69-e T5）', () {
    final toc = testToc();
    final raw = _json('$testVolumeDir/chinese-knowledge-points.json');
    final units = raw['units'] as Map<String, dynamic>;
    expect(
      units.keys.map(int.parse).toList()..sort(),
      toc.unitNumbers,
      reason: '知识点映射的单元集合应与目录一致',
    );
    // 册编码 g<年级><a|b> → chinese.g<年级>.v<1|2>；换册只换数据，不改此处。
    final m = RegExp(r'^g(\d+)([ab])$').firstMatch(toc.volume)!;
    final vol = m[2] == 'a' ? 1 : 2;
    final prefix = 'chinese.g${m[1]}.v$vol.';
    final idRe = RegExp(r'"(chinese\.[^"]+)"');
    for (final e in units.entries) {
      final seg = int.parse(e.key).toString().padLeft(2, '0');
      final unitSeg = '.u$seg.';
      final ids = idRe.allMatches(jsonEncode(e.value)).map((x) => x[1]!);
      expect(ids, isNotEmpty, reason: '单元 ${e.key}');
      for (final id in ids) {
        expect(isValidChineseKnowledgePointId(id), isTrue, reason: id);
        expect(id.startsWith(prefix), isTrue, reason: '$id 前缀应为 $prefix');
        expect(id.contains(unitSeg), isTrue, reason: '$id 应属单元 ${e.key}');
      }
    }
  });

  test('判星按知识点：同一步骤内不同课次的知识点互不混算', () {
    final m = _mastery();
    final g = ChineseGrowth();
    final k1 = map.kpFor(1, 'match', 'po'); // 第 1 课
    final k3 = map.kpFor(1, 'match', 'song'); // 第 3 课
    expect(k1, isNot(k3));
    final pub = ChineseMasteryPublisher(
      userId: UserId('u-1'),
      sender: (_) async {},
    );
    for (var i = 0; i < 5; i++) {
      final u = g.record(m, k1, 'match', true);
      pub.enqueueUpdate(k1, u);
    }
    expect(g.states[k1]!.stars, 1);
    expect(g.states.containsKey(k3), isFalse);
    expect(pub.pendingCount, 1);
    // 步骤星级取最低知识点：第 3 课未达标，整步仍为 0 星。
    expect(g.starsOf(map, 1, 'match'), 0);
  });

  test('成长记录 v2 往返，v1 旧记录仍可读', () {
    final m = _mastery();
    final g = ChineseGrowth();
    final k = map.kpFor(1, 'sentence', 'sf1');
    g.record(m, k, 'sentence', true);
    final back = ChineseGrowth.tryParse(g.toJson())!;
    expect(back.states[k]!.answers.length, 1);
    expect(back.states[k]!.answers.single.application, isTrue);
    expect(
      ChineseGrowth.tryParse(
        '{"version":1,"xp":0,"states":{"u1.match":{"stars":1,"answers":[]}}}',
      ),
      isNotNull,
    );
  });
}
