// MA-49-c：概念动画与搭建题改为目录数据（S-54-a 契约）。
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/catalog/math_catalog.dart';
import 'package:lelexue_math/dragbuild/drag_build_math.dart';
import 'package:lelexue_math/dragbuild/drag_build_puzzles.dart';
import 'package:lelexue_math/units/unit_concepts.dart';

const _fakeCatalog =
    '{"schema":1,"edition":"zzz","volume":"g9b","subject":"math",'
    '"kpPrefix":"math.zzz.g9b","conceptsFile":"concepts.json",'
    '"buildPuzzlesFile":"build_puzzles.json",'
    '"units":[{"no":1,"title":"假","dataFile":null,"applyDataFile":null,'
    '"allowedGames":["observe_choice"],"guideOpening":"o","entryText":"e",'
    '"unlockLevel":1,"lessons":[{"no":1,"title":"课","kps":["k001"]}]}]}';

const _fakeConcepts =
    '{"schema":1,"concepts":[{"key":"u01_x_a","unitNo":1,'
    '"knowledgePoints":["k001"],"captions":["一","二","三","四"]}]}';

const _fakePuzzles =
    '{"schema":1,"unitNo":1,"puzzles":[{"id":"build.a1","kind":"a",'
    '"level":1,"kp":"k001","prompt":"p","front":[1,0,0],"hint":"h"}]}';

String _editions() => jsonEncode({
  'schema': 1,
  'subject': 'math',
  'defaultEdition': 'pep',
  'defaultVolume': 'g3a',
  'editions': [
    for (final c in [
      ['pep', 'g3a'],
      ['zzz', 'g9b'],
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
                'status': 'published',
              },
            ],
          },
        ],
      },
  ],
});

void main() {
  tearDown(() async {
    await loadMathCatalog((p) async => File(p).readAsString(), force: true);
  });

  test('默认册：11 段概念动画与 15 道搭建题来自数据', () {
    expect(unitConcepts.length, 11);
    expect(buildPuzzles.length, 15);
    expect(buildPuzzles.first.id, 'math.g3.v1.u01.build.a1');
    expect(buildPuzzles.first.knowledgePointId, 'math.g3.v1.u01.k001');
  });

  test('换一份目录数据，概念动画与搭建题随之变化，代码不改', () async {
    Future<String> read(String p) async => switch (p) {
      'assets/editions.json' => _editions(),
      'assets/zzz/g9b/catalog.json' => _fakeCatalog,
      'assets/zzz/g9b/concepts.json' => _fakeConcepts,
      'assets/zzz/g9b/build_puzzles.json' => _fakePuzzles,
      _ => File(p).readAsString(),
    };
    await loadMathCatalog(read, edition: 'zzz', volume: 'g9b', force: true);
    expect(unitConcepts.map((c) => c.key), ['u01_x_a']);
    expect(unitConceptForItem('math.zzz.g9b.u01.k001')!.key, 'u01_x_a');
    // 其他册的前缀不会误触发
    expect(unitConceptForItem('math.g3.v1.u01.k001'), isNull);
    expect(buildPuzzles.single.id, 'math.zzz.g9b.u01.build.a1');
    expect(buildPuzzles.single.kind, BuildKind.a);
  });

  test('附属数据格式错误时抛 FormatException', () {
    expect(() => parseUnitConcepts('[]'), throwsFormatException);
    expect(
      () => parseUnitConcepts(_fakeConcepts.replaceAll('"三",', '')),
      throwsFormatException,
    );
    expect(() => parseBuildPuzzles('{}', 'p'), throwsFormatException);
    expect(
      () => parseBuildPuzzles(_fakePuzzles.replaceAll('"a"', '"z"'), 'p'),
      throwsFormatException,
    );
    expect(
      () => parseBuildPuzzles(
        _fakePuzzles.replaceAll('"level":1', '"level":4'),
        'p',
      ),
      throwsFormatException,
    );
  });
}
