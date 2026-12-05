import 'package:flutter_test/flutter_test.dart';
import 'package:shared/question/question_validator.dart';

/// S-13-e：物理题型登记（question-model-physics-audit.md）与校验器回归。
const physicsRegistry = <String, String>{
  'physics.choice': 'choice',
  'physics.ruler_read': 'text',
  'physics.speed_value': 'text',
  'physics.motion_classify': 'choice',
};

Map<String, dynamic> item(String type, Map<String, dynamic> answer,
        {List<Map<String, dynamic>>? options, Map<String, dynamic>? params}) =>
    {
      'id': 'physics.g8.v1.u01.i101',
      'subject': 'physics',
      'stage': 'junior',
      'grade': 8,
      'volume': 1,
      'unit': 'u01',
      'knowledgePoints': ['physics.g8.v1.u01.k001'],
      'itemType': type,
      'level': 1,
      'difficulty': 1,
      'stem': {'text': '题干'},
      if (options != null) 'options': options,
      'answer': answer,
      if (params != null) 'params': params,
      'explanation': {'text': '解析'},
      'source': {'origin': 'original'},
      'version': 1,
      'status': 'draft',
    };

List<Map<String, dynamic>> opts(List<String> t) =>
    [for (final x in t) {'text': x}];

List<String> rules(Map<String, dynamic> q) =>
    validateQuestion(q, registry: physicsRegistry).map((e) => e.rule).toList();

void main() {
  test('四类物理题型按登记的 answer.kind 通过校验', () {
    final items = [
      item('physics.ruler_read', {
        'kind': 'text',
        'accepted': ['2.45 cm'],
      }, params: {'startCm': 1.0, 'endCm': 3.45}),
      item('physics.speed_value', {
        'kind': 'text',
        'accepted': ['0.5 m/s'],
      }, params: {'distanceM': 10, 'timeS': 20}),
      item('physics.motion_classify', {'kind': 'choice', 'index': 0},
          options: opts(['匀速', '变速']),
          params: {'intervalS': 1, 'cumulativeM': [2, 4, 6]}),
      item('physics.choice', {'kind': 'choice', 'index': 1},
          options: opts(['路边的树', '所乘列车的车厢', '电线杆', '对面列车'])),
    ];
    for (final q in items) {
      expect(validateQuestion(q, registry: physicsRegistry), isEmpty,
          reason: q['itemType'] as String);
    }
  });

  test('V9 answer.kind 与登记不符；V5 前缀须为 physics', () {
    final wrong = item('physics.ruler_read', {'kind': 'choice', 'index': 0},
        options: opts(['甲', '乙']));
    expect(rules(wrong), contains('V9'));
    final kp = item('physics.ruler_read', {
      'kind': 'text',
      'accepted': ['1 cm'],
    })
      ..['knowledgePoints'] = ['math.g8.v1.u01.k001'];
    expect(rules(kp), contains('V5'));
  });

  test('params 必须是对象；选项文本重复被拒', () {
    final bad = item('physics.ruler_read', {
      'kind': 'text',
      'accepted': ['1 cm'],
    })
      ..['params'] = [1, 2];
    expect(rules(bad), contains('V2'));
    final dup = item('physics.motion_classify', {'kind': 'choice', 'index': 0},
        options: opts(['匀速', '匀速']));
    expect(rules(dup), contains('V8'));
  });
}
