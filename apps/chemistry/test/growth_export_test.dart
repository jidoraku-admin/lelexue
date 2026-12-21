import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/chemistry_catalog.dart';
import 'package:lelexue_chemistry/growth_export.dart';
import 'package:lelexue_chemistry/scoring/chemistry_scoring.dart';
import 'package:shared/core/core.dart';
import 'package:shared/progress/progress_store.dart';

// 测试构造的最小目录（不是课本内容）。
const _fake = '''
{
  "schema": 1,
  "idPrefix": "chemistry.g9.v1.",
  "dropPoint": "u01.k001",
  "knowledgePoints": [
    {"id": "u01.k001", "title": "假知识点一"},
    {"id": "u01.k002", "title": "  "},
    {"id": "u02.k001", "title": "假知识点三"}
  ],
  "level2Entries": [],
  "playFiles": {},
  "lessons": []
}
''';

const _interval = Duration(hours: 24);

void main() {
  final catalog = parseChemistryCatalog(_fake);
  final t0 = DateTime.utc(2026, 12, 1, 8);

  Future<ProgressStorage> storeWithTwoStar(
    String user,
    List<String> shortIds,
  ) async {
    final storage = InMemoryProgressStorage();
    final s = ChemistryScoring(userId: UserId(user), reviewInterval: _interval);
    for (final id in shortIds) {
      for (var i = 0; i < 5; i++) {
        s.recordAnswer(
          knowledgePointId: catalog.fullId(id),
          level: 2,
          correct: true,
          answeredAt: t0,
          questionId: 'q$i',
        );
      }
    }
    await storage.write(
      ProgressKey(
        subject: SubjectCode.chemistry,
        userId: UserId(user),
        scope: 'progress',
      ),
      jsonEncode(s.toJson()),
    );
    return storage;
  }

  test('名称表来自目录，用完整 id，空名称不导出', () {
    expect(chemistryKnowledgePointNames(catalog: catalog), {
      'chemistry.g9.v1.u01.k001': '假知识点一',
      'chemistry.g9.v1.u02.k001': '假知识点三',
    });
  });

  test('已上线总数取目录清单', () {
    expect(chemistryPublishedKnowledgePointCount(catalog: catalog), 3);
    expect(
      chemistryPublishedKnowledgePointCount(catalog: const ChemistryCatalog()),
      0,
    );
  });

  test('没有调度记录时待复习数为 0', () async {
    expect(
      await dueCount(
        'nobody',
        storage: InMemoryProgressStorage(),
        catalog: catalog,
      ),
      0,
    );
    expect(await dueCount('  ', catalog: catalog), 0);
  });

  test('2★ 满间隔的知识点计入待复习，未到期不计', () async {
    final storage = await storeWithTwoStar('u1', ['u01.k001', 'u02.k001']);
    expect(
      await dueCount(
        'u1',
        storage: storage,
        catalog: catalog,
        interval: _interval,
        now: t0.add(_interval),
      ),
      2,
    );
    expect(
      await dueCount(
        'u1',
        storage: storage,
        catalog: catalog,
        interval: _interval,
        now: t0.add(const Duration(hours: 1)),
      ),
      0,
    );
  });

  test('只读本人记录，他人记录不计入', () async {
    final storage = await storeWithTwoStar('u1', ['u01.k001']);
    expect(
      await dueCount(
        'u2',
        storage: storage,
        catalog: catalog,
        now: t0.add(const Duration(days: 9)),
      ),
      0,
    );
  });
}
