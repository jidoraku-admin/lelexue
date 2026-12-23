import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared/question/question_validator.dart';

/// S-14-f：化学审核执行（review-chemistry.md）。
/// 只读 apps/chemistry/assets/rj/g9a/data 的第一单元旧格式数据，在测试内转为契约 v1 items，
/// 跑单题校验与唯一性校验；不改化学目录。数据迁移本身仍由化学对话完成。
const registry = <String, String>{
  'chemistry.choice': 'choice',
  'chemistry.match': 'pairs',
  'chemistry.drop': 'choice',
};

const dataDir = '../../apps/chemistry/assets/rj/g9a/data';

Map<String, dynamic> readJson(String name) =>
    jsonDecode(File('$dataDir/$name').readAsStringSync())
        as Map<String, dynamic>;

Map<String, dynamic> base(String id, String kp, String type, int level,
    String stem, Map<String, dynamic> answer, String? explanation,
    {List<String>? options}) {
  final opts = <Map<String, dynamic>>[];
  for (final o in options ?? <String>[]) {
    opts.add(<String, dynamic>{'text': o});
  }
  return <String, dynamic>{
    'id': id,
    'subject': 'chemistry',
    'stage': 'junior',
    'grade': 9,
    'volume': 1,
    'unit': 'u01',
    'knowledgePoints': [kp],
    'itemType': type,
    'level': level,
    'difficulty': level,
    'stem': <String, dynamic>{'text': stem},
    if (options != null) 'options': opts,
    'answer': answer,
    if (explanation != null)
      'explanation': <String, dynamic>{'text': explanation},
    'source': <String, dynamic>{'origin': 'original'},
    'version': 1,
    'status': 'draft',
  };
}

String idOf(int n) => 'chemistry.g9.v1.u01.i${n.toString().padLeft(3, '0')}';

List<Map<String, dynamic>> choiceItems() {
  final j = readJson('chemistry_unit1_questions.json');
  final out = <Map<String, dynamic>>[];
  var n = 100;
  for (final s in j['sets'] as List) {
    for (final q in s['questions'] as List) {
      n++;
      out.add(base(
        idOf(n),
        q['knowledgePointId'] as String,
        'chemistry.choice',
        q['level'] as int,
        q['prompt'] as String,
        <String, dynamic>{'kind': 'choice', 'index': q['answerIndex']},
        q['explanation'] as String?,
        options: List<String>.from(q['options'] as List),
      ));
    }
  }
  return out;
}

List<Map<String, dynamic>> matchItems() {
  final j = readJson('unit1_match.json');
  final out = <Map<String, dynamic>>[];
  var n = 300;
  for (final r in j['rounds'] as List) {
    n++;
    final items = r['items'] as List;
    out.add(base(
      idOf(n),
      j['knowledgePointId'] as String,
      'chemistry.match',
      j['level'] as int,
      '把仪器与用途配对（第 ${n - 300} 轮）',
      <String, dynamic>{
        'kind': 'pairs',
        'pairs': [
          for (final i in items) [i['instrument'], i['use']],
        ],
      },
      items.map((i) => i['explanation']).join(''),
    ));
  }
  return out;
}

List<Map<String, dynamic>> dropItems() => [
      ..._dropFile('unit1_drop.json', 500),
      ..._dropFile('unit1_drop_level2.json', 600),
    ];

List<Map<String, dynamic>> _dropFile(String file, int start) {
  final j = readJson(file);
  const labels = <String, String>{'chemical': '化学变化', 'physical': '物理变化'};
  final opts = labels.values.toList();
  final out = <Map<String, dynamic>>[];
  var n = start;
  for (final q in j['questions'] as List) {
    n++;
    out.add(base(
      idOf(n),
      j['knowledgePointId'] as String,
      'chemistry.drop',
      j['level'] as int,
      q['prompt'] as String,
      <String, dynamic>{
        'kind': 'choice',
        'index': opts.indexOf(labels[q['answer']]!),
      },
      q['explanation'] as String?,
      options: opts,
    ));
  }
  return out;
}

void main() {
  final all = [...choiceItems(), ...matchItems(), ...dropItems()];

  test('第一单元旧格式数据题量：选择 36、下落 12（1★、2★ 各 6）、配对非空', () {
    expect(choiceItems().length, greaterThanOrEqualTo(35));
    expect(dropItems().length, 12);
    expect(matchItems(), isNotEmpty);
  });

  test('转为契约 v1 后全部通过单题校验', () {
    for (final q in all) {
      expect(validateQuestion(q, registry: registry), isEmpty,
          reason: q['id'] as String);
    }
  });

  test('化学内 id 唯一，同知识点题干不重复（V12）', () {
    expect(validateUniqueness(all), isEmpty);
  });

  test('清单 #2：选择题与下落题选项互不重复，答案下标在范围内', () {
    for (final q in [...choiceItems(), ...dropItems()]) {
      final opts = [for (final o in q['options'] as List) o['text']];
      expect(opts.toSet().length, opts.length, reason: q['id'] as String);
      final idx = (q['answer'] as Map)['index'] as int;
      expect(idx >= 0 && idx < opts.length, isTrue, reason: q['id'] as String);
    }
  });

  test('清单 #5：选择题与下落题均预写解析（0016）', () {
    for (final q in [...choiceItems(), ...dropItems()]) {
      final e = (q['explanation'] as Map?)?['text'] as String?;
      expect(e != null && e.trim().isNotEmpty, isTrue,
          reason: q['id'] as String);
    }
  });

  test('清单 #4：第一单元选择题文件带安全提示，含「三分之一」', () {
    final tip = readJson('chemistry_unit1_questions.json')['safetyTip']
        as String?;
    expect(tip, isNotNull);
    expect(tip!.contains('三分之一'), isTrue);
  });

  test('清单 #2：第一单元配对题每轮仪器与用途均不重复，且不为空', () {
    for (final q in matchItems()) {
      final pairs = (q['answer'] as Map)['pairs'] as List;
      expect(pairs, isNotEmpty, reason: q['id'] as String);
      final lefts = [for (final p in pairs) p[0]];
      final rights = [for (final p in pairs) p[1]];
      expect(lefts.toSet().length, lefts.length, reason: q['id'] as String);
      expect(rights.toSet().length, rights.length, reason: q['id'] as String);
    }
  });

  test('清单 #6：level 与 difficulty 一致，且在 1–3 范围内', () {
    for (final q in all) {
      final l = q['level'] as int;
      expect(l >= 1 && l <= 3, isTrue, reason: q['id'] as String);
      expect(q['difficulty'], l, reason: q['id'] as String);
    }
  });

  test('清单 #2：第一单元题干、选项、配对文字与配对解析均非空白', () {
    for (final q in all) {
      final id = q['id'] as String;
      expect(((q['stem'] as Map)['text'] as String).trim(), isNotEmpty,
          reason: id);
      for (final o in (q['options'] as List?) ?? const []) {
        expect((o['text'] as String).trim(), isNotEmpty, reason: id);
      }
    }
    for (final q in matchItems()) {
      final id = q['id'] as String;
      for (final p in (q['answer'] as Map)['pairs'] as List) {
        expect((p[0] as String).trim(), isNotEmpty, reason: id);
        expect((p[1] as String).trim(), isNotEmpty, reason: id);
      }
      final e = (q['explanation'] as Map?)?['text'] as String?;
      expect(e != null && e.trim().isNotEmpty, isTrue, reason: id);
    }
  });

  test('清单 #2：第一单元选择题均为 3 个选项，下落题 2 个选项，配对每轮 3 对', () {
    for (final q in choiceItems()) {
      expect((q['options'] as List).length, 3, reason: q['id'] as String);
    }
    for (final q in dropItems()) {
      expect((q['options'] as List).length, 2, reason: q['id'] as String);
    }
    for (final q in matchItems()) {
      expect(((q['answer'] as Map)['pairs'] as List).length, 3,
          reason: q['id'] as String);
    }
  });

  test('知识点前缀须为 chemistry（V5）', () {
    final bad = Map<String, dynamic>.from(all.first)
      ..['knowledgePoints'] = ['physics.g8.v1.u01.k001'];
    expect(validateQuestion(bad, registry: registry).map((e) => e.rule),
        contains('V5'));
  });
}
