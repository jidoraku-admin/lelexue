import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared/question/question_validator.dart';

/// S-13-g：英语题型登记与第一单元现有题库（apps/english）的契约回归。
/// 只读英语数据文件；迁移与数据修改由英语对话在 apps/english 内完成。
const englishRegistry = <String, String>{
  'choose': 'choice',
  'listen_choose': 'choice',
  'complete_dialogue': 'choice',
  'judge_passage': 'choice',
  'transform': 'text',
};

final _dir = Directory('../../apps/english/assets/data/question_bank');

/// 英语题库条目不带学科、学段、年级、册、单元，由 id 与文件头补齐。
Map<String, dynamic> adapt(Map<String, dynamic> q, String unit) {
  final m = RegExp(r'^english\.g(\d+)\.v(\d)\.').firstMatch(q['id'] as String)!;
  return {
    'subject': 'english',
    'stage': 'primary',
    'grade': int.parse(m.group(1)!),
    'volume': int.parse(m.group(2)!),
    'unit': unit,
    ...q,
  };
}

void main() {
  final files = _dir.existsSync()
      ? (_dir
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.json'))
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path)))
      : <File>[];

  test('英语第一单元题库文件存在', () {
    expect(files, isNotEmpty);
  });

  for (final f in files) {
    test('${f.uri.pathSegments.last} 全部题目通过校验', () {
      final d = jsonDecode(f.readAsStringSync()) as Map<String, dynamic>;
      final qs = (d['questions'] as List).cast<Map<String, dynamic>>();
      expect(qs, isNotEmpty);
      for (final q in qs) {
        // 遗留：transform 一个题型同时用了 text 与 sequence 两种 answer.kind，
        // 而登记表一个题型只能对应一种。此处按实际 kind 选登记，并在下一个
        // 测试里固定这一事实，待英语对话拆为两个题型后删除（见 PR 描述）。
        final reg = q['itemType'] == 'transform'
            ? {'transform': (q['answer'] as Map)['kind'] as String}
            : englishRegistry;
        final issues =
            validateQuestion(adapt(q, d['unit'] as String), registry: reg);
        expect(issues, isEmpty, reason: '${q['id']}: $issues');
      }
    });
  }

  test('遗留：transform 题含 sequence 型答案，按单一登记会报 V9', () {
    final f = files.firstWhere((f) => f.path.endsWith('unit1_transform.json'));
    final d = jsonDecode(f.readAsStringSync()) as Map<String, dynamic>;
    final bad = (d['questions'] as List)
        .cast<Map<String, dynamic>>()
        .where((q) => validateQuestion(adapt(q, d['unit'] as String),
                registry: englishRegistry)
            .any((e) => e.rule == 'V9'))
        .toList();
    expect(bad, isNotEmpty);
    expect(
        bad.every((q) => (q['answer'] as Map)['kind'] == 'sequence'), isTrue);
  });

  test('V6：未登记的英语题型被拒', () {
    final q = adapt({
      'id': 'english.g3.v1.u01.x001',
      'knowledgePoints': ['english.g3.v1.u01.k001'],
      'itemType': 'spell',
      'difficulty': 1,
      'stem': {'text': 'x'},
      'answer': {
        'kind': 'text',
        'accepted': ['a']
      },
      'source': {'origin': 'original'},
      'version': 1,
      'status': 'draft',
    }, 'u01');
    expect(validateQuestion(q, registry: englishRegistry).map((e) => e.rule),
        contains('V6'));
  });
}
