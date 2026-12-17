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
    for (var u = 1; u <= 8; u++) {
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
