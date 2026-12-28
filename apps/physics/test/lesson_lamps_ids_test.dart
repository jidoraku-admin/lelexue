// PH-IN-155：上报的知识点 id 必须被服务端接受；课完成口径统一走共享判定。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/core/catalog.dart';
import 'package:lelexue_physics/data/knowledge_points.dart';
import 'package:lelexue_physics/growth/growth.dart';
import 'package:shared/core/core.dart';
import 'package:shared/progress/lesson_lamps.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late KnowledgePointTable table;
  setUpAll(() async {
    table = KnowledgePointTable.parse(
      File('assets/pep/g8a/data/knowledge-points.json').readAsStringSync(),
    );
    await PhysicsCatalog.ensureLoaded(
      read: (a) async => File(a).readAsStringSync(),
    );
  });

  test('知识点表里的 id 全部通过服务端格式', () {
    for (final p in table.points) {
      expect(isServerAcceptableKnowledgePointId(p.id), isTrue, reason: p.id);
    }
  });

  test('旧格式（physics.ch01.p2 / .boss）原样不合格，换算后合格', () {
    expect(isServerAcceptableKnowledgePointId('physics.ch01.p2'), isFalse);
    expect(
      serverKnowledgePointId(table, 'physics.ch01.p2'),
      'physics.g8.v1.u01.k002',
    );
    expect(serverKnowledgePointId(table, 'physics.ch01.boss'), isNotNull);
  });

  test('所有发出 id 的来源（slice、boss、页面/关卡结算）换算后都被服务端接受', () {
    final cat = PhysicsCatalog.current;
    final locals = <String>[];
    for (var ch = 1; ch <= cat.unitCount; ch++) {
      final u = cat.unit(ch);
      locals.addAll(grantsForBoss(ch).map((g) => g.knowledgePointId));
      for (final s in u.steps) {
        if (s.type == 'slice') {
          locals.addAll(
            grantsForSlice(s.level!).map((g) => g.knowledgePointId),
          );
        } else if (s.page != null) {
          locals.add('physics.${u.code}.${s.page}');
        }
      }
      for (final l in u.levels) {
        locals.add('physics.${u.code}.${l.id}');
      }
    }
    expect(locals, isNotEmpty);
    for (final id in locals) {
      final out = serverKnowledgePointId(table, id);
      expect(out, isNotNull, reason: id);
      expect(isServerAcceptableKnowledgePointId(out!), isTrue, reason: id);
    }
  });

  test('Boss（k900）与页面键散列出的 id 换算后一定在知识点名称表内（PH-IN-172）', () {
    final cat = PhysicsCatalog.current;
    final names = {for (final p in table.points) p.id};
    final emitted = <String>[];
    for (var ch = 1; ch <= cat.unitCount; ch++) {
      final u = cat.unit(ch);
      emitted.add(physicsKnowledgePointId(u.code, 'boss'));
      for (final s in u.steps) {
        if (s.page != null) emitted.add(physicsKnowledgePointId(u.code, s.page!));
      }
      for (final l in u.levels) {
        emitted.add(physicsKnowledgePointId(u.code, l.id));
      }
    }
    var outsideTable = 0;
    for (final id in emitted) {
      if (!names.contains(id)) outsideTable++;
      final out = serverKnowledgePointId(table, id);
      expect(out, isNotNull, reason: id);
      expect(names.contains(out), isTrue, reason: '$id → $out 不在名称表内，hub 不会计入已学');
      expect(out!.split('.')[3], id.split('.')[3], reason: '应归到同一单元');
    }
    expect(outsideTable, greaterThan(0), reason: '本测试要覆盖到表外 id');
  });

  test('发布队列丢弃不合格 id，不发请求', () async {
    final sent = <Map<String, Object?>>[];
    final pub = PhysicsMasteryPublisher(
      userId: UserId('test-student'),
      sender: (p) async => sent.add(p),
    );
    pub.enqueue(const MasteryGrant('physics.ch01.p2', 2));
    pub.enqueue(const MasteryGrant('physics.g8.v1.u01.k002', 2));
    await pub.flush();
    expect(sent.map((p) => p['knowledgePointId']), ['physics.g8.v1.u01.k002']);
  });

  test('共享判定：闯灯不借整章 Boss；本课没有闯关则不要求闯灯', () {
    final done = judgeLessonLamps(
      const LessonLampFacts(
        learned: true,
        practiced: true,
        dared: false,
        hasDare: false,
      ),
    );
    expect(done.allDone, isTrue);
    expect(done.status, LessonLampStatus.done);
    final pending = judgeLessonLamps(
      const LessonLampFacts(learned: true, practiced: true, dared: false),
    );
    expect(pending.allDone, isFalse);
    expect(countDoneLessons([done, pending]), 1);
  });
}
