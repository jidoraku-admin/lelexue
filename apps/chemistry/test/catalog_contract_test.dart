import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/chemistry_catalog.dart';
import 'package:lelexue_chemistry/content/lessons.dart';
import 'package:lelexue_chemistry/slices/progress_page.dart';

// 假版本数据（测试构造的最小目录，不是课本内容）：只换目录数据，不改 .dart。
const _fake = '''
{
  "schema": 1,
  "idPrefix": "chemistry.fk.g1a.",
  "dropPoint": "u01.k001",
  "knowledgePoints": [{"id": "u01.k001", "title": "假知识点"}],
  "level2Entries": [],
  "playFiles": {"1": {"experiments": "assets/fk/g1a/x.json"}},
  "lessons": [
    {"id": "u01.l1", "title": "假课一", "kind": "lesson", "points": ["u01.k001"]},
    {"id": "u01.l2", "title": "假课二", "kind": "lesson"}
  ]
}
''';

void main() {
  final saved = chemistryCatalog;
  tearDown(() => installChemistryCatalog(saved));

  test('换目录数据即换课表、知识点表与 id 前缀', () {
    installChemistryCatalog(
      parseChemistryCatalog(_fake, unitTitles: {1: '假单元'}),
    );
    expect(chemistryLessons.map((l) => l.id), ['u01.l1', 'u01.l2']);
    expect(lessonsOfUnit(1).first.title, '假课一');
    expect(lessonsOfUnit(2), isEmpty);
    expect(
      chemistryLessons.first.ownsPoint('chemistry.fk.g1a.u01.k001'),
      isTrue,
    );
    final kps = chemistryKnowledgePoints;
    expect(kps.single.id, 'chemistry.fk.g1a.u01.k001');
    expect(kps.single.unitTitle, '假单元');
    expect(chemistryCatalog.shortId('chemistry.fk.g1a.u01.k001'), 'u01.k001');
    expect(chemistryCatalog.playFiles[1]!.experiments, 'assets/fk/g1a/x.json');
  });

  test('现册目录：进度页知识点来自数据', () {
    expect(
      chemistryKnowledgePoints.length,
      chemistryCatalog.knowledgePoints.length,
    );
    expect(
      chemistryKnowledgePoints.first.unitTitle,
      chemistryCatalog.unitTitles[1],
    );
  });

  test('目录格式不合法时抛出 FormatException', () {
    expect(() => parseChemistryCatalog('[]'), throwsFormatException);
    expect(
      () => parseChemistryCatalog(_fake.replaceFirst('"u01.l2"', '"u01.l1"')),
      throwsFormatException,
    );
  });
}
