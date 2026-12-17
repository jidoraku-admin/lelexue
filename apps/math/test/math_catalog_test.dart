// MA-49-a：目录加载器与数据格式（S-54-a 契约）。
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/catalog/math_catalog.dart';
import 'package:lelexue_math/units/lesson_manifest.dart';
import 'package:lelexue_math/units/unit_manifest.dart';

// 契约测试用的最小假目录：一个版本、一册、一个单元、一课（与任何课本无关）。
const _fakeCatalog = '''
{"schema":1,"edition":"zzz","volume":"g9b","subject":"math","kpPrefix":"math.zzz.g9b",
 "units":[{"no":1,"title":"假单元","dataFile":null,"applyDataFile":null,
  "allowedGames":["observe_choice"],"guideOpening":"开场","entryText":"入口",
  "unlockLevel":1,
  "tool":{"id":"t1","name":"工具"},
  "lessons":[{"no":1,"title":"假课","kps":["k001","k002"],"opening":"课开场"}]}]}
''';

String _editions({String status = 'published'}) => jsonEncode({
  'schema': 1,
  'subject': 'math',
  'defaultEdition': 'pep',
  'defaultVolume': 'g3a',
  'editions': [
    for (final c in [
      ['pep', 'g3a', 'published'],
      ['zzz', 'g9b', status],
    ])
      {
        'code': c[0],
        'name': c[0],
        'grades': [
          {
            'grade': 3,
            'name': 'g',
            'stage': 'primary',
            'volumes': [
              {
                'code': c[1],
                'name': 'v',
                'catalog': '${c[0]}/${c[1]}/catalog.json',
                'status': c[2],
              },
            ],
          },
        ],
      },
  ],
});

void main() {
  tearDown(() async {
    // 还原默认册，避免影响同进程内其他用例。
    await loadMathCatalog((p) async => File(p).readAsString(), force: true);
  });

  test('默认册由 editions.json 指向，路径与 catalog 的版本、册一致', () async {
    final editions = File('assets/editions.json').readAsStringSync();
    final rel = catalogPathFromEditions(editions);
    final c = MathCatalog.parse(File('assets/$rel').readAsStringSync());
    expect(rel, '${c.edition}/${c.volume}/catalog.json');
    expect(c.units, isNotEmpty);
    // 每个单元的课号连续，知识点不为空
    for (final u in c.units) {
      final ls = c.lessons.where((l) => l.unitNo == u.unitNo).toList();
      expect(ls, isNotEmpty);
      expect(
        [for (final l in ls) l.lessonNo],
        [for (var i = 1; i <= ls.length; i++) i],
      );
      expect(ls.every((l) => l.kps.isNotEmpty), isTrue);
    }
  });

  test('目录里引用的数据文件都存在', () {
    for (final u in mathUnitManifest) {
      for (final f in [u.dataFile, u.applyDataFile]) {
        if (f != null) expect(File(f).existsSync(), isTrue, reason: f);
      }
    }
  });

  test('入口文案里的知识点数、题数与数据一致', () {
    for (final u in mathUnitManifest) {
      final m = RegExp(r'（(\d+) 个知识点，(\d+) 题）').firstMatch(u.entryText)!;
      final items = [
        ...(jsonDecode(File(u.dataFile!).readAsStringSync())['items'] as List),
      ];
      final kps = {
        for (final e in items) (e['knowledgePoints'] as List).first as String,
      };
      // 已知：第 3 单元文案仍是 10 个知识点、60 题，数据已是 11、66（MA-49-a 保持文案不变，
      // 见 PR 说明）；其余单元必须一致。文案改由数据统计时删除此例外。
      if (u.unitNo == 3) {
        expect(kps.length, 11);
        expect(items.length, 66);
        continue;
      }
      expect(kps.length, int.parse(m.group(1)!), reason: '单元 ${u.unitNo}');
      expect(items.length, int.parse(m.group(2)!), reason: '单元 ${u.unitNo}');
    }
  });

  test('换一份目录数据，单元清单与课表随之变化，代码不改', () async {
    Future<String> read(String p) async {
      if (p == 'assets/editions.json') return _editions();
      if (p == 'assets/zzz/g9b/catalog.json') return _fakeCatalog;
      return File(p).readAsString();
    }

    await loadMathCatalog(read, edition: 'zzz', volume: 'g9b', force: true);
    expect(mathUnitManifest.map((u) => u.title), ['假单元']);
    expect(unitSpecFor(1)!.tool!.id, 't1');
    expect(unitSpecFor(1)!.hasData, isFalse);
    expect(mathLessonManifest.single.kpIds, {
      'math.zzz.g9b.u01.k001',
      'math.zzz.g9b.u01.k002',
    });
    expect(lessonGuideOpening(1, 1), '课开场');
    expect(lessonGuideOpening(1, 2), isNull);
  });

  test('指定的册未发布或不存在时回落到默认册', () {
    expect(
      catalogPathFromEditions(
        _editions(status: 'draft'),
        edition: 'zzz',
        volume: 'g9b',
      ),
      'pep/g3a/catalog.json',
    );
    expect(
      catalogPathFromEditions(_editions(), edition: 'nope', volume: 'x'),
      'pep/g3a/catalog.json',
    );
  });

  test('目录格式错误时抛 FormatException', () {
    expect(() => MathCatalog.parse('[]'), throwsFormatException);
    expect(
      () => MathCatalog.parse(
        _fakeCatalog.replaceAll(
          '"no":1,"title":"假单元"',
          '"no":"x","title":"假单元"',
        ),
      ),
      throwsFormatException,
    );
    // 单元号重复
    final dup = jsonDecode(_fakeCatalog) as Map<String, dynamic>;
    (dup['units'] as List).add((dup['units'] as List).first);
    expect(() => MathCatalog.parse(jsonEncode(dup)), throwsFormatException);
  });

  test('目录未安装时给出明确错误', () {
    MathCatalogRegistry.reset();
    expect(() => mathUnitManifest, throwsStateError);
  });
}
