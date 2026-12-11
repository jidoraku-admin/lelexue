import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared/question/question_validator.dart';

/// S-14-f：化学审核执行第四至第七单元 drop / match 回归
/// （补 chemistry_unit4_7_review_flow_test 未覆盖的部分）。
/// 只读 docs/data/chemistry-uN-drop.json、chemistry-uN-match.json，测试内转契约 v1 items；不改化学目录。
const registry = <String, String>{
  'chemistry.match': 'pairs',
  'chemistry.drop': 'choice',
};

const labels = <int, Map<String, String>>{
  4: {'element': '单质', 'compound': '化合物'},
  5: {'balanced': '已配平', 'unbalanced': '未配平'},
  6: {'co': '一氧化碳', 'co2': '二氧化碳'},
  7: {'fossil': '化石能源', 'new': '新能源'},
};

Map<String, dynamic> readJson(int u, String kind) => jsonDecode(
        File('../../docs/data/chemistry-u$u-$kind.json').readAsStringSync())
    as Map<String, dynamic>;

Map<String, dynamic> base(int u, int n, String kp, String type, int level,
    String stem, Map<String, dynamic> answer, String? explanation,
    {List<String>? options}) {
  final un = 'u0$u';
  return <String, dynamic>{
    'id': 'chemistry.g9.v1.$un.i${n.toString().padLeft(3, '0')}',
    'subject': 'chemistry',
    'stage': 'junior',
    'grade': 9,
    'volume': 1,
    'unit': un,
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

List<Map<String, dynamic>> dropItems(int u) {
  final j = readJson(u, 'drop');
  final map = labels[u]!;
  final opts = map.values.toList();
  var n = 500;
  return [
    for (final q in j['questions'] as List)
      base(
        u,
        ++n,
        j['knowledgePointId'] as String,
        'chemistry.drop',
        j['level'] as int,
        q['prompt'] as String,
        <String, dynamic>{
          'kind': 'choice',
          'index': opts.indexOf(map[q['answer']] ?? ''),
        },
        q['explanation'] as String?,
        options: opts,
      ),
  ];
}

List<Map<String, dynamic>> matchItems(int u) {
  final j = readJson(u, 'match');
  var n = 300;
  return [
    for (final r in j['rounds'] as List)
      base(
        u,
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
  for (final u in [4, 5, 6, 7]) {
    group('第$u单元 drop/match', () {
      final drops = dropItems(u);
      final matches = matchItems(u);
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
          expect(kp.startsWith('chemistry.g9.v1.u0$u.'), isTrue,
              reason: q['id'] as String);
        }
      });
    });
  }
}
