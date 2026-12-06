import 'package:flutter_test/flutter_test.dart';
import 'package:shared/question/question_validator.dart';

/// S-14-e：物理审核执行流水线回归（review-physics-execution.md）。
const registry = <String, String>{
  'physics.choice': 'choice',
  'physics.ruler_read': 'text',
  'physics.speed_value': 'text',
  'physics.motion_classify': 'choice',
};

Map<String, dynamic> q(String id,
        {String status = 'draft',
        int version = 1,
        Map<String, dynamic>? review}) =>
    {
      'id': id,
      'subject': 'physics',
      'stage': 'junior',
      'grade': 8,
      'volume': 1,
      'unit': 'u01',
      'knowledgePoints': ['physics.g8.v1.u01.k001'],
      'itemType': 'physics.ruler_read',
      'level': 1,
      'difficulty': 1,
      'stem': {'text': '读数'},
      'answer': {
        'kind': 'text',
        'accepted': ['2.45 cm'],
      },
      'explanation': {'text': '解析'},
      'source': {'origin': 'original'},
      'version': version,
      'status': status,
      if (review != null) 'review': review,
    };

const a = 'physics.g8.v1.u01.i101';

void main() {
  test('整批物理题通过单题与唯一性校验', () {
    final batch = [q(a), q('physics.g8.v1.u01.i102')];
    for (final x in batch) {
      expect(validateQuestion(x, registry: registry), isEmpty);
    }
    expect(validateUniqueness(batch), isEmpty);
  });

  test('V12 同 id 同版本重复被拒', () {
    expect(validateUniqueness([q(a), q(a)]).map((e) => e.rule), contains('V12'));
  });

  test('V14 发布须审核通过且有审核人', () {
    final bad = q(a,
        status: 'published', review: {'result': 'fail', 'reviewer': ' '});
    final rules = validateQuestion(bad, registry: registry).map((e) => e.rule);
    expect(rules, contains('V14'));
  });

  test('V13、V15 状态流转与已发布修改须 version + 1', () {
    final pub = q(a, status: 'published');
    expect(validateTransition(pub, q(a, status: 'draft')).map((e) => e.rule),
        contains('V13'));
    expect(
        validateTransition(pub, q(a, status: 'pending_review'))
            .map((e) => e.rule),
        contains('V15'));
    expect(validateTransition(pub, q(a, status: 'pending_review', version: 2)),
        isEmpty);
  });
}
