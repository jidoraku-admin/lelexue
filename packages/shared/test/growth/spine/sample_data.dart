// 成长主线样例数据：数学三年级上册第一单元（growth-spine.md §10），格式与真实表一致。
import 'package:shared/growth/spine/spine.dart';
import 'package:shared/progress/progress_store.dart';

Map<String, Object?> ladderJson({bool withPhysics = false, bool extraVolume = false}) => {
      'schema': 1,
      'titles': [
        {'titleId': 'tongsheng', 'order': 1, 'name': '童生', 'stage': 'primary', 'academy': 'mengguan', 'powerPerSegment': 100},
        {'titleId': 'xiucai', 'order': 2, 'name': '秀才', 'stage': 'junior', 'academy': 'xianxue', 'powerPerSegment': 120},
        {'titleId': 'juren', 'order': 3, 'name': '举人', 'stage': 'senior', 'academy': 'fuxue', 'powerPerSegment': 140},
        {'titleId': 'jinshi', 'order': 4, 'name': '进士', 'stage': 'bachelor', 'academy': 'guozijian', 'powerPerSegment': 160, 'reserved': true},
      ],
      'volumes': [
        {
          'volumeId': 'math.pep.g3a',
          'subject': 'math',
          'titleId': 'tongsheng',
          'finishSegments': 3,
          'unitGains': {'u01': 40, 'u02': 35, 'u03': 30, 'u04': 40, 'u05': 35, 'u06': 40, 'u07': 35},
          'finishBonus': 45,
        },
        if (withPhysics)
          {
            'volumeId': 'physics.pep.g8a',
            'subject': 'physics',
            'titleId': 'xiucai',
            'finishSegments': 4,
            'unitGains': {'p01': 200, 'p02': 200},
            'finishBonus': 80,
          },
        if (extraVolume)
          {
            'volumeId': 'math.pep.g3b',
            'subject': 'math',
            'titleId': 'tongsheng',
            'finishSegments': 3,
            'unitGains': {'b01': 150, 'b02': 100},
            'finishBonus': 50,
          },
      ],
      'overall': {
        'ranks': [
          {'titleId': 'tongsheng', 'minTotalSegments': 1},
          {'titleId': 'xiucai', 'minTotalSegments': 20},
        ],
      },
    };

Map<String, Object?> beltJson() => {
      'schema': 1,
      'belts': [
        {'titleId': 'tongsheng', 'material': 'cloth', 'ramp': ['#F2EFE6', '#E8DCB8', '#C9D9C1', '#B7CBD9']},
        {'titleId': 'xiucai', 'material': 'brocade', 'ramp': ['#4A6FA5', '#3D5A8C', '#7A5C9E']},
      ],
    };

const _kp = 'math.g3.v1.u01.k00';

Map<String, Object?> gearJson() => {
      'schema': 1, 'subject': 'math', 'edition': 'pep', 'volume': 'g3a',
      'gear': [
        for (final (i, name) in ['俯观镜', '正面点数', '圆柱笔筒', '平放方砚', '遮挡心算', '方匣'].indexed)
          {
            'gearId': 'math.g3a.g.u01.k00${i + 1}',
            'knowledgePointId': '$_kp${i + 1}',
            'kind': (i == 1 || i == 4) ? 'move' : 'gear',
            'tiers': [
              {'level': 1, 'name': name, 'art': 'growth/art/g$i.svg'},
              if (i == 0) {'level': 2, 'name': '$name·精', 'art': 'growth/art/g0b.svg'},
            ],
          },
      ],
    };

Map<String, Object?> abilityJson() => {
      'schema': 1, 'subject': 'math', 'edition': 'pep', 'volume': 'g3a',
      'abilities': [
        {
          'abilityId': 'math.view.top',
          'name': '能从上面看',
          'requires': [
            {'gearId': 'math.g3a.g.u01.k001', 'minLevel': 1},
            {'gearId': 'math.g3a.g.u01.k003', 'minLevel': 1},
            {'gearId': 'math.g3a.g.u01.k004', 'minLevel': 1},
          ],
          'mode': 'all',
        },
        {
          'abilityId': 'math.view.count',
          'name': '会数方块',
          'requires': [
            {'gearId': 'math.g3a.g.u01.k002', 'minLevel': 1},
            {'gearId': 'math.g3a.g.u01.k005', 'minLevel': 1},
          ],
          'mode': 'any',
        },
      ],
    };

Map<String, Object?> unlockJson() => {
      'schema': 1, 'subject': 'math', 'edition': 'pep', 'volume': 'g3a',
      'unlocks': [
        {
          'unlockId': 'math.g3a.u.u01.build',
          'kind': 'stage',
          'target': 'build',
          'requiresAbilities': ['math.view.top'],
          'requiresRank': null,
        },
        {
          'unlockId': 'math.g3a.u.u01.honor_mode',
          'kind': 'mode',
          'target': 'count',
          'requiresAbilities': ['math.view.count'],
          'requiresRank': {'titleId': 'tongsheng', 'minSegments': 1},
        },
      ],
    };

Map<String, Object?> examJson() => {
      'schema': 1, 'subject': 'math', 'edition': 'pep', 'volume': 'g3a',
      'unitExam': {
        'default': {'perKp': 1, 'minTotal': 5, 'passRatio': 0.67, 'retake': 'unlimited', 'reseed': true},
        'overrides': {'u01': {'examiner': 'math.examiner.shishi'}},
      },
      'volumeFinal': {
        'total': 20, 'coverUnits': 'all', 'minPerKp': 1, 'passRatio': 0.7,
        'retake': 'unlimited', 'reseed': true, 'requiresUnitExams': 'all',
      },
    };

Map<String, Object?> codexJson() => {
      'schema': 1, 'subject': 'math', 'edition': 'pep', 'volume': 'g3a',
      'book': {'bookId': 'math.g3a.codex', 'title': '观象册', 'cover': 'growth/art/codex_cover.svg'},
      'pages': [
        for (var i = 1; i <= 7; i++)
          {
            'pageId': 'math.g3a.codex.u0$i',
            'unitId': 'u0$i',
            'title': '第$i单元',
            'summary': ['站的位置不同，看到的形状可能不同'],
            'kps': ['$_kp$i'],
          },
      ],
    };

RankLadder sampleLadder({bool withPhysics = false, bool extraVolume = false}) =>
    RankLadder.fromJson(ladderJson(withPhysics: withPhysics, extraVolume: extraVolume));

VolumeData sampleMathVolume() => VolumeData.fromJson(
      gear: gearJson(),
      abilities: abilityJson(),
      unlocks: unlockJson(),
      exam: examJson(),
      codex: codexJson(),
    );

InMemoryGrowthSpine sampleSpine({bool withPhysics = false, bool extraVolume = false, ProgressStorage? storage}) =>
    InMemoryGrowthSpine(
      ladder: sampleLadder(withPhysics: withPhysics, extraVolume: extraVolume),
      belts: BeltTable.fromJson(beltJson()),
      volumes: [sampleMathVolume()],
      storage: storage,
    );
