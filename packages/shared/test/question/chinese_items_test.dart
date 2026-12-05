import 'package:flutter_test/flutter_test.dart';
import 'package:shared/question/question_validator.dart';

/// S-13-d：语文题型登记（question-model-chinese-audit.md）与校验器回归。
const chineseRegistry = <String, String>{
  'chinese.match_char_pinyin': 'pairs',
  'chinese.pick_by_radical': 'choice',
  'chinese.word_chain': 'multi',
  'chinese.timed_choice': 'choice',
  'chinese.fill_word': 'choice',
  'chinese.reading_choice': 'choice',
};

Map<String, dynamic> item(String type, Map<String, dynamic> answer,
        {List<Map<String, dynamic>>? options}) =>
    {
      'id': 'chinese.g3a.u01.i001',
      'subject': 'chinese',
      'stage': 'primary',
      'grade': 3,
      'volume': 1,
      'unit': 'u01',
      'knowledgePoints': ['chinese.g3a.u01.k001'],
      'itemType': type,
      'difficulty': 1,
      'stem': {'text': '题干'},
      if (options != null) 'options': options,
      'answer': answer,
      'source': {'origin': 'original'},
      'version': 1,
      'status': 'draft',
    };

List<Map<String, dynamic>> opts(List<String> t) =>
    [for (final x in t) {'text': x}];

List<String> rules(Map<String, dynamic> q) =>
    validateQuestion(q, registry: chineseRegistry).map((e) => e.rule).toList();

void main() {
  test('六类语文题型按登记的 answer.kind 通过校验', () {
    final items = [
      item('chinese.match_char_pinyin', {
        'kind': 'pairs',
        'pairs': [
          ['坡', 'pō'],
          ['球', 'qiú'],
        ],
      }),
      item('chinese.pick_by_radical', {'kind': 'choice', 'index': 0},
          options: opts(['扬', '坡'])),
      item('chinese.word_chain', {
        'kind': 'multi',
        'indexes': [0, 2],
      }, options: opts(['扬', '坡', '挨'])),
      item('chinese.timed_choice', {'kind': 'choice', 'index': 1},
          options: opts(['湿', '笛'])),
      item('chinese.fill_word', {'kind': 'choice', 'index': 0},
          options: opts(['诵', '详'])),
      item('chinese.reading_choice', {'kind': 'choice', 'index': 1},
          options: opts(['甲', '乙', '丙'])),
    ];
    for (final q in items) {
      expect(validateQuestion(q, registry: chineseRegistry), isEmpty,
          reason: q['itemType'] as String);
    }
  });

  test('V9 answer.kind 与登记不符；V5 知识点前缀须为 chinese', () {
    final wrong = item('chinese.fill_word', {
      'kind': 'text',
      'accepted': ['诵'],
    });
    expect(rules(wrong), contains('V9'));
    final kp = item('chinese.fill_word', {'kind': 'choice', 'index': 0},
        options: opts(['诵', '详']))
      ..['knowledgePoints'] = ['math.g3a.u01.k001'];
    expect(rules(kp), contains('V5'));
  });

  test('V8 配对重复与选项文本重复被拒', () {
    final dup = item('chinese.match_char_pinyin', {
      'kind': 'pairs',
      'pairs': [
        ['坡', 'pō'],
        ['坡', 'qiú'],
      ],
    });
    expect(rules(dup), contains('V8'));
    final same = item('chinese.timed_choice', {'kind': 'choice', 'index': 0},
        options: opts(['湿', '湿']));
    expect(rules(same), contains('V8'));
  });
}
