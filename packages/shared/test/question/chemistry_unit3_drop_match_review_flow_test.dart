import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared/question/question_validator.dart';

/// S-14-f：化学审核执行第三单元 drop / match 回归
/// （补 chemistry_unit3_review_flow_test 未覆盖的部分）。
/// 只读 docs/data/chemistry-u3-drop.json、chemistry-u3-match.json，测试内转契约 v1 items；不改化学目录。
const registry = <String, String>{
  'chemistry.match': 'pairs',
  'chemistry.drop': 'choice',
};

const labels = <String, String>{
  'physical': '物理变化',
  'chemical': '化学变化',
};

Map<String, dynamic> readJson(String kind) => jsonDecode(
        File('../../docs/data/chemistry-u3-$kind.json').readAsStringSync())
    as Map<String, dynamic>;

Map<String, dynamic> base(int n, String kp, String type, int level,
    String stem, Map<String, dynamic> answer, String? explanation,
    {List<String>? options}) {
  return <String, dynamic>{
    'id': 'chemistry.g9.v1.u03.i${n.toString().padLeft(3, '0')}',
    'subject': 'chemistry',
    'stage': 'junior',
    'grade': 9,
    'volume': 1,
    'unit': 'u03',
    'knowledgePoints': [kp],
    'itemType': type,
    'level': level,
    'difficulty': level,
    'stem': <String, dynamic>{'text': stem},
    if (options != null)
      'options': [
        for (final o in options) <String, dynamic>{'text': o},
      ],
    'answer': answer,
    if (explanation != null)
      'explanation': <String, dynamic>{'text': explanation},
    'source': <String, dynamic>{'origin': 'original'},
    'version': 1,
    'status': 'draft',
  };
}

List<Map<String, dynamic>> dropItems() {
  final j = readJson('drop');
  final opts = labels.values.toList();
  var n = 500;
  return [
    for (final q in j['questions'] as List)
      base(
        ++n,
        j['knowledgePointId'] as String,
        'chemistry.drop',
        j['level'] as int,
        q['prompt'] as String,
        <String, dynamic>{
          'kind': 'choice',
          'index': opts.indexOf(labels[q['answer']] ?? ''),
        },
        q['explanation'] as String?,
        options: opts,
      ),
  ];
}

List<Map<String, dynamic>> matchItems() {
  final j = readJson('match');
  var n = 300;
  return [
    for (final r in j['rounds'] as List)
      base(
        ++n,
        j['knowledgePointId'] as String,
        'chemistry.match',
        j['level'] as int,
        '把名称与说明配对（第 ${n - 300} 轮）',
        <String, dynamic>{
          'kind': 'pairs',
          'pairs': [
            for (final i in r['items'] as List) [i['term'], i['meaning']],
          ],
        },
        (r['items'] as List).map((i) => i['explanation']).join(''),
      ),
  ];
}

void main() {
  group('第3单元 drop/match', () {
    final drops = dropItems();
    final matches = matchItems();
    final all = [...drops, ...matches];

    test('drop 6 题、match 2 轮（每轮 3 对）', () {
      expect(drops.length, 6);
      expect(matches.length, 2);
      for (final m in matches) {
        expect(((m['answer'] as Map)['pairs'] as List).length, 3);
      }
    });

    test('drop 答案标签均能映射到选项', () {
      for (final q in drops) {
        expect((q['answer'] as Map)['index'], greaterThanOrEqualTo(0),
            reason: q['id'] as String);
      }
    });

    test('转为契约 v1 后全部通过单题校验', () {
      for (final q in all) {
        expect(validateQuestion(q, registry: registry), isEmpty,
            reason: q['id'] as String);
      }
    });

    test('id 唯一，同知识点题干不重复（V12）', () {
      expect(validateUniqueness(all), isEmpty);
    });

    test('match 每轮左右两列各自不重复', () {
      for (final m in matches) {
        final pairs = (m['answer'] as Map)['pairs'] as List;
        expect(pairs.map((p) => p[0]).toSet().length, pairs.length);
        expect(pairs.map((p) => p[1]).toSet().length, pairs.length);
      }
    });

    test('每题均预写解析（0016），知识点属本单元', () {
      for (final q in all) {
        final e = (q['explanation'] as Map?)?['text'] as String?;
        expect(e != null && e.trim().isNotEmpty, isTrue,
            reason: q['id'] as String);
        final kp = (q['knowledgePoints'] as List).first as String;
        expect(kp.startsWith('chemistry.g9.v1.u03.'), isTrue,
            reason: q['id'] as String);
      }
    });
  });
}
